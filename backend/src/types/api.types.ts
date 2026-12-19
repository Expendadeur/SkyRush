/**
 * src/types/api.types.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Types standardisés pour les réponses API REST du backend.
 * ─────────────────────────────────────────────────────────────────────────────
 */

export interface ApiSuccessResponse<T> {
  success: true;
  data: T;
  meta?: {
    page: number;
    limit: number;
    total: number;
  };
}

export interface ApiErrorResponse {
  success: false;
  error: {
    code: string;
    message: string;
    timestamp: string;
    details?: any;
  };
}

export type ApiResponse<T> = ApiSuccessResponse<T> | ApiErrorResponse;
