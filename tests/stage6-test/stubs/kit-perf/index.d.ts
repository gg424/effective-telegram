export namespace hilog {
  export function info(domain: number, tag: string, format: string, ...args: Array<Object>): void;
  export function warn(domain: number, tag: string, format: string, ...args: Array<Object>): void;
  export function error(domain: number, tag: string, format: string, ...args: Array<Object>): void;
}
