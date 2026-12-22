import { z } from 'zod';
export const credentialsSchema = z.object({ email: z.string().trim().email().max(254), password: z.string().min(10).max(128) });
export const signupSchema = credentialsSchema.extend({ displayName: z.string().trim().min(2).max(60) });
export const supportSchema = z.object({ email: z.string().trim().email().max(254), message: z.string().trim().min(5).max(2000), ticketToken: z.string().uuid().optional() });
