export type Bindings = {
  FIREBASE_PROJECT_ID: string;
  OPENAI_MODEL: string;
  ALLOWED_ORIGINS: string;
  OPENAI_API_KEY: string;
  USER_RATE_LIMITER: {
    limit(input: { key: string; delta?: number }): Promise<{ success: boolean }>;
  };
};
export type AppEnv = {
  Bindings: Bindings;
  Variables: { userId: string };
};
