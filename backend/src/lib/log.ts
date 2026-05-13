import { logger } from "firebase-functions";

/**
 * Thin wrapper so we have one place to enrich every log line with the
 * deploy region, function name, and request id when available.
 *
 * Cloud Logging interprets the `severity` field on the JSON payload, which
 * `firebase-functions/logger` emits for us.
 */
export const log = {
  debug:  (msg: string, fields: Record<string, unknown> = {}) => logger.debug(msg, fields),
  info:   (msg: string, fields: Record<string, unknown> = {}) => logger.info(msg, fields),
  warn:   (msg: string, fields: Record<string, unknown> = {}) => logger.warn(msg, fields),
  error:  (msg: string, fields: Record<string, unknown> = {}) => logger.error(msg, fields),
};
