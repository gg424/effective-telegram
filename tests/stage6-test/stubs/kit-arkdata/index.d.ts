export namespace relationalStore {
  export type ValueType = null | number | string | boolean | Uint8Array;
  export type ValuesBucket = Record<string, ValueType>;

  export enum SecurityLevel {
    S1 = 1,
    S2 = 2,
    S3 = 3,
    S4 = 4
  }

  export enum ConflictResolution {
    ON_CONFLICT_REPLACE = 5
  }

  export interface StoreConfig {
    name: string;
    securityLevel: SecurityLevel;
  }

  export interface ResultSet {
    goToFirstRow(): boolean;
    goToNextRow(): boolean;
    getColumnIndex(columnName: string): number;
    getString(columnIndex: number): string;
    getLong(columnIndex: number): number;
    getDouble(columnIndex: number): number;
    close(): void;
  }

  export class RdbPredicates {
    constructor(name: string);
    equalTo(field: string, value: ValueType): RdbPredicates;
    orderByAsc(field: string): RdbPredicates;
    orderByDesc(field: string): RdbPredicates;
    limitAs(value: number): RdbPredicates;
  }

  export interface RdbStore {
    version: number;
    insert(table: string, values: ValuesBucket, conflict?: ConflictResolution): Promise<number>;
    update(values: ValuesBucket, predicates: RdbPredicates): Promise<number>;
    delete(predicates: RdbPredicates): Promise<number>;
    query(predicates: RdbPredicates, columns?: Array<string>): Promise<ResultSet>;
    querySql(sql: string, bindArgs?: Array<ValueType>): Promise<ResultSet>;
    executeSql(sql: string, bindArgs?: Array<ValueType>): Promise<void>;
    beginTransaction(): void;
    commit(): void;
    rollBack(): void;
    close(): Promise<void>;
  }

  export function getRdbStore(context: Object, config: StoreConfig): Promise<RdbStore>;
}

export namespace preferences {
  export type ValueType = number | string | boolean;

  export interface Options {
    name: string;
  }

  export interface Preferences {
    getSync(key: string, defValue: ValueType): ValueType;
    putSync(key: string, value: ValueType): void;
    hasSync(key: string): boolean;
    flush(): Promise<void>;
  }

  export function getPreferences(context: Object, options: Options): Promise<Preferences>;
}

export type ValuesBucket = relationalStore.ValuesBucket;

export interface TestHooks {
  reset(): void;
  setFailWrites(fail: boolean): void;
  setFailTransactions(fail: boolean): void;
  setFailOpen(fail: boolean): void;
  setVersion(version: number): void;
  getOpenCalls(): number;
  getTableRowCount(table: string): number;
  getRawValue(table: string, keyColumn: string, keyValue: string, valueColumn: string): string | null;
  execSql(sql: string): void;
  insertRaw(table: string, values: Record<string, string | number | boolean>): Promise<void>;
}

export const __test: TestHooks;
