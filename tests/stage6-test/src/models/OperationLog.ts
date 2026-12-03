import { LogCategory, LogSource } from './Enums';

export interface OperationLog {
  id: number;
  category: LogCategory;
  source: LogSource;
  message: string;
  detail: string;
  createdAt: number;
}
