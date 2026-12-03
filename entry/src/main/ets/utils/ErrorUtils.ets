export function toError(value: Object): Error {
  if (value instanceof Error) {
    return value;
  }
  return new Error(`未知错误：${JSON.stringify(value)}`);
}
