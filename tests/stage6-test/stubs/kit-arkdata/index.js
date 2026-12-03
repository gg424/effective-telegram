'use strict';

const { DatabaseSync } = require('node:sqlite');

let db = new DatabaseSync(':memory:');

const state = {
  version: 0,
  failWrites: false,
  failTransactions: false,
  failOpen: false,
  openCalls: 0
};

function quoteIdent(name) {
  if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(name)) {
    throw new Error(`非法 SQL 标识符：${name}`);
  }
  return `"${name}"`;
}

function ensureWritable() {
  if (state.failWrites) {
    throw new Error('模拟数据库写入失败');
  }
}

class FakeResultSet {
  constructor(rows, columns) {
    this.rows = rows;
    this.columns = columns;
    this.index = -1;
    this.closed = false;
  }

  goToFirstRow() {
    if (this.rows.length === 0) {
      return false;
    }
    this.index = 0;
    return true;
  }

  goToNextRow() {
    if (this.index + 1 >= this.rows.length) {
      return false;
    }
    this.index++;
    return true;
  }

  getColumnIndex(columnName) {
    const index = this.columns.indexOf(columnName);
    if (index < 0) {
      throw new Error(`ResultSet 列不存在：${columnName}`);
    }
    return index;
  }

  current() {
    if (this.index < 0 || this.index >= this.rows.length) {
      throw new Error('ResultSet 当前没有行');
    }
    return this.rows[this.index];
  }

  getString(columnIndex) {
    const value = this.current()[this.columns[columnIndex]];
    return value === null || value === undefined ? '' : String(value);
  }

  getLong(columnIndex) {
    const value = Number(this.current()[this.columns[columnIndex]]);
    return Number.isFinite(value) ? value : 0;
  }

  getDouble(columnIndex) {
    const value = Number(this.current()[this.columns[columnIndex]]);
    return Number.isFinite(value) ? value : 0;
  }

  close() {
    this.closed = true;
  }
}

class RdbPredicates {
  constructor(name) {
    this.table = name;
    this.conditions = [];
    this.order = [];
    this.limit = null;
  }

  equalTo(field, value) {
    this.conditions.push({ field, value });
    return this;
  }

  orderByAsc(field) {
    this.order.push({ field, ascending: true });
    return this;
  }

  orderByDesc(field) {
    this.order.push({ field, ascending: false });
    return this;
  }

  limitAs(value) {
    this.limit = value;
    return this;
  }
}

function whereClause(predicates) {
  if (predicates.conditions.length === 0) {
    return { sql: '', params: [] };
  }
  const parts = predicates.conditions.map((condition) => {
    return `${quoteIdent(condition.field)} = ?`;
  });
  return {
    sql: `WHERE ${parts.join(' AND ')}`,
    params: predicates.conditions.map((condition) => condition.value)
  };
}

function orderClause(predicates) {
  if (predicates.order.length === 0) {
    return '';
  }
  const parts = predicates.order.map((order) => {
    return `${quoteIdent(order.field)} ${order.ascending ? 'ASC' : 'DESC'}`;
  });
  return `ORDER BY ${parts.join(', ')}`;
}

function rowsToSet(rows, columns) {
  let actualColumns = columns;
  if (!actualColumns) {
    actualColumns = rows.length > 0 ? Object.keys(rows[0]) : [];
  }
  return new FakeResultSet(rows, actualColumns);
}

const store = {
  get version() {
    return state.version;
  },

  set version(value) {
    state.version = value;
  },

  async insert(table, values, conflict) {
    ensureWritable();
    const keys = Object.keys(values);
    if (keys.length === 0) {
      throw new Error('插入数据不能为空');
    }
    const columns = keys.map(quoteIdent).join(', ');
    const placeholders = keys.map(() => '?').join(', ');
    const prefix = conflict === 5 ? 'INSERT OR REPLACE' : 'INSERT';
    const sql = `${prefix} INTO ${quoteIdent(table)} (${columns}) VALUES (${placeholders})`;
    const result = db.prepare(sql).run(...keys.map((key) => values[key]));
    return Number(result.lastInsertRowid);
  },

  async update(values, predicates) {
    ensureWritable();
    const keys = Object.keys(values);
    if (keys.length === 0) {
      throw new Error('更新数据不能为空');
    }
    const assignments = keys.map((key) => `${quoteIdent(key)} = ?`).join(', ');
    const where = whereClause(predicates);
    const sql = `UPDATE ${quoteIdent(predicates.table)} SET ${assignments} ${where.sql}`;
    const params = keys.map((key) => values[key]).concat(where.params);
    const result = db.prepare(sql).run(...params);
    return Number(result.changes);
  },

  async delete(predicates) {
    ensureWritable();
    const where = whereClause(predicates);
    const sql = `DELETE FROM ${quoteIdent(predicates.table)} ${where.sql}`;
    const result = db.prepare(sql).run(...where.params);
    return Number(result.changes);
  },

  async query(predicates, columns) {
    const columnSql = columns && columns.length > 0
      ? columns.map(quoteIdent).join(', ')
      : '*';
    const where = whereClause(predicates);
    const order = orderClause(predicates);
    let sql = `SELECT ${columnSql} FROM ${quoteIdent(predicates.table)} ${where.sql} ${order}`;
    const params = where.params.slice();
    if (predicates.limit !== null) {
      sql += ' LIMIT ?';
      params.push(predicates.limit);
    }
    const rows = db.prepare(sql).all(...params);
    return rowsToSet(rows, columns);
  },

  async querySql(sql, bindArgs) {
    const rows = db.prepare(sql).all(...(bindArgs || []));
    return rowsToSet(rows);
  },

  async executeSql(sql) {
    ensureWritable();
    db.exec(sql);
  },

  beginTransaction() {
    if (state.failTransactions) {
      throw new Error('模拟事务开启失败');
    }
    db.exec('BEGIN');
  },

  commit() {
    db.exec('COMMIT');
  },

  rollBack() {
    db.exec('ROLLBACK');
  },

  async close() {
    return;
  }
};

async function getRdbStore(context, config) {
  state.openCalls++;
  if (state.failOpen) {
    throw new Error('模拟数据库打开失败');
  }
  return store;
}

const preferenceStores = new Map();

async function getPreferences(context, options) {
  const name = typeof options === 'string' ? options : options.name;
  if (!preferenceStores.has(name)) {
    preferenceStores.set(name, new Map());
  }
  const data = preferenceStores.get(name);
  return {
    getSync(key, defValue) {
      return data.has(key) ? data.get(key) : defValue;
    },
    putSync(key, value) {
      data.set(key, value);
    },
    hasSync(key) {
      return data.has(key);
    },
    async flush() {
      return;
    }
  };
}

const testHooks = {
  reset() {
    db.close();
    db = new DatabaseSync(':memory:');
    state.version = 0;
    state.failWrites = false;
    state.failTransactions = false;
    state.failOpen = false;
    state.openCalls = 0;
    preferenceStores.clear();
  },
  setFailWrites(fail) {
    state.failWrites = fail;
  },
  setFailTransactions(fail) {
    state.failTransactions = fail;
  },
  setFailOpen(fail) {
    state.failOpen = fail;
  },
  setVersion(version) {
    state.version = version;
  },
  getOpenCalls() {
    return state.openCalls;
  },
  getTableRowCount(table) {
    const row = db.prepare(`SELECT COUNT(*) AS total FROM ${quoteIdent(table)}`).get();
    return Number(row.total);
  },
  getRawValue(table, keyColumn, keyValue, valueColumn) {
    const sql = `SELECT ${quoteIdent(valueColumn)} AS value FROM ${quoteIdent(table)} ` +
      `WHERE ${quoteIdent(keyColumn)} = ?`;
    const row = db.prepare(sql).get(String(keyValue));
    return row && row.value !== undefined && row.value !== null ? String(row.value) : null;
  },
  execSql(sql) {
    db.exec(sql);
  },
  async insertRaw(table, values) {
    const keys = Object.keys(values);
    const columns = keys.map(quoteIdent).join(', ');
    const placeholders = keys.map(() => '?').join(', ');
    const sql = `INSERT INTO ${quoteIdent(table)} (${columns}) VALUES (${placeholders})`;
    db.prepare(sql).run(...keys.map((key) => values[key]));
  }
};

exports.relationalStore = {
  SecurityLevel: { S1: 1, S2: 2, S3: 3, S4: 4 },
  ConflictResolution: { ON_CONFLICT_REPLACE: 5 },
  RdbPredicates,
  getRdbStore
};
exports.preferences = { getPreferences };
exports.__test = testHooks;
