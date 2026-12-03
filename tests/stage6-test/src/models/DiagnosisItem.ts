import { DiagnosisCategory, EventSeverity } from './Enums';

export interface DiagnosisItem {
  id: string;
  category: DiagnosisCategory;
  severity: EventSeverity;
  title: string;
  evidence: string;
  recommendation: string;
  affectedDeviceId: string;
}
