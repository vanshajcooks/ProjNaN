import crypto from 'crypto';
import { config } from '../config/env.js';

function getAesKey() {
  const secret = config.encryptionKey || config.jwtSecret;
  return crypto.createHash('sha256').update(secret).digest();
}

/**
 * Encrypt sensitive tokens (e.g. GitHub PATs) using AES-256-GCM.
 */
export function encryptSecret(plaintext) {
  if (!plaintext) return null;
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv('aes-256-gcm', getAesKey(), iv);
  const encrypted = Buffer.concat([cipher.update(String(plaintext), 'utf8'), cipher.final()]);
  const tag = cipher.getAuthTag();
  return `enc:${iv.toString('hex')}:${tag.toString('hex')}:${encrypted.toString('hex')}`;
}

/**
 * Decrypt AES-256-GCM encrypted values; returns plaintext as-is if not prefixed with "enc:".
 */
export function decryptSecret(stored) {
  if (!stored) return null;
  if (!String(stored).startsWith('enc:')) return stored;

  const parts = String(stored).split(':');
  if (parts.length !== 4) return null;

  const [, ivHex, tagHex, dataHex] = parts;
  const decipher = crypto.createDecipheriv(
    'aes-256-gcm',
    getAesKey(),
    Buffer.from(ivHex, 'hex')
  );
  decipher.setAuthTag(Buffer.from(tagHex, 'hex'));
  const decrypted = Buffer.concat([
    decipher.update(Buffer.from(dataHex, 'hex')),
    decipher.final(),
  ]);
  return decrypted.toString('utf8');
}

/**
 * Deterministic SHA-256 hash for JWT revocation lookups.
 */
export function hashToken(token) {
  return crypto.createHash('sha256').update(String(token)).digest('hex');
}

/**
 * Constant-time HMAC-SHA256 verification for GitHub webhooks (X-Hub-Signature-256).
 */
export function verifyHmacSignature(rawBody, signatureHeader, secret) {
  if (!secret || !signatureHeader || !rawBody) return false;
  const expected = 'sha256=' + crypto.createHmac('sha256', secret).update(rawBody).digest('hex');
  const sigBuf = Buffer.from(String(signatureHeader));
  const expBuf = Buffer.from(expected);
  if (sigBuf.length !== expBuf.length) return false;
  return crypto.timingSafeEqual(sigBuf, expBuf);
}
