import { RiskLevel, SurvivalLevel } from './Enums';

export interface SurvivalAssessment {
  index: number;
  level: SurvivalLevel;
  levelLabel: string;
  riskLevel: RiskLevel;
  riskLabel: string;
  riskReasons: string[];
  resourceScore: number;
  environmentScore: number;
  deviceScore: number;
  protectionScore: number;
  baseScore: number;
  eventPenalty: number;
  degradationCap: number;
  degradationReasons: string[];
}
