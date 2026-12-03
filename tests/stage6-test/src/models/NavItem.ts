export enum ModuleKey {
  DASHBOARD = 'dashboard',
  DEVICES = 'devices',
  AUTOMATION = 'automation',
  ENVIRONMENT = 'environment',
  RESOURCES = 'resources',
  EVENTS = 'events',
  STATISTICS = 'statistics',
  DIAGNOSTICS = 'diagnostics',
  PROFILE = 'profile'
}

export interface NavItem {
  key: ModuleKey;
  title: string;
  glyph: string;
}

export const PRIMARY_NAV_ITEMS: NavItem[] = [
  { key: ModuleKey.DASHBOARD, title: '总览', glyph: '总' },
  { key: ModuleKey.DEVICES, title: '设备', glyph: '设' },
  { key: ModuleKey.ENVIRONMENT, title: '环境', glyph: '境' },
  { key: ModuleKey.RESOURCES, title: '资源', glyph: '资' },
  { key: ModuleKey.PROFILE, title: '我的', glyph: '我' }
];

export const SECONDARY_NAV_ITEMS: NavItem[] = [
  { key: ModuleKey.AUTOMATION, title: '自动化规则', glyph: '自' },
  { key: ModuleKey.EVENTS, title: '事件中心', glyph: '警' },
  { key: ModuleKey.STATISTICS, title: '数据统计', glyph: '统' },
  { key: ModuleKey.DIAGNOSTICS, title: '诊断与日志', glyph: '诊' }
];

export function navTitle(key: ModuleKey): string {
  switch (key) {
    case ModuleKey.DASHBOARD:
      return '基地总览';
    case ModuleKey.DEVICES:
      return '设备中心';
    case ModuleKey.AUTOMATION:
      return '自动化规则';
    case ModuleKey.ENVIRONMENT:
      return '环境监测';
    case ModuleKey.RESOURCES:
      return '资源管理';
    case ModuleKey.EVENTS:
      return '事件中心';
    case ModuleKey.STATISTICS:
      return '数据统计';
    case ModuleKey.DIAGNOSTICS:
      return '诊断与日志';
    case ModuleKey.PROFILE:
      return '我的基地';
    default:
      return '未知模块';
  }
}
