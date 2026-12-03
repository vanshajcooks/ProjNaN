import nodemailer from 'nodemailer';
import { config } from '../config/env.js';

let cachedTransporter = null;

function getTransporter() {
  if (cachedTransporter) return cachedTransporter;
  if (!config.smtp.host || !config.smtp.user || !config.smtp.pass) {
    return null;
  }

  cachedTransporter = nodemailer.createTransport({
    host: config.smtp.host,
    port: config.smtp.port,
    secure: config.smtp.port === 465,
    auth: {
      user: config.smtp.user,
      pass: config.smtp.pass,
    },
  });

  return cachedTransporter;
}

/**
 * Transactional email dispatcher using Nodemailer SMTP when configured.
 * Falls back cleanly to console logging in dev/test when SMTP env vars are unset.
 */
export const emailService = {
  async sendEmail({ to, subject, text, html }) {
    const transporter = config.nodeEnv !== 'test' ? getTransporter() : null;

    if (transporter) {
      try {
        const info = await transporter.sendMail({
          from: config.smtp.from || config.smtp.user,
          to,
          subject,
          text,
          html,
        });
        console.log(`[Email][SMTP] Sent to ${to} (messageId: ${info.messageId})`);
        return { delivered: true, transport: 'smtp', messageId: info.messageId };
      } catch (err) {
        console.error(`[Email][SMTP] Failed to send to ${to}:`, err.message);
        return { delivered: false, transport: 'smtp', error: err.message };
      }
    }

    if (config.nodeEnv !== 'test') {
      console.log(`[Email][Dev] To: ${to} | Subject: ${subject} | Body: ${text}`);
    }
    return { delivered: true, transport: 'console' };
  },

  sendVerificationEmail(email, token) {
    const link = `${config.appUrl}/verify-email?token=${token}`;
    return this.sendEmail({
      to: email,
      subject: 'Verify your ProjNaN email address',
      text: `Welcome to ProjNaN! Verify your email by opening: ${link}`,
      html: `
        <div style="font-family: sans-serif; max-width: 520px; margin: 0 auto; padding: 24px; background: #0d0e13; color: #f8fafc; border-radius: 12px; border: 1px solid #262934;">
          <h2 style="margin: 0 0 12px; color: #ffffff;">PROJ<span style="color: #f43f5e;">NaN.</span></h2>
          <p style="color: #cbd5e1; line-height: 1.6;">Click the button below to verify your email address:</p>
          <a href="${link}" style="display: inline-block; margin: 16px 0; padding: 12px 20px; background: #8b5cf6; color: #ffffff; text-decoration: none; border-radius: 8px; font-weight: 600;">Verify Email Address</a>
          <p style="color: #94a3b8; font-size: 12px; word-break: break-all;">Or copy this link: ${link}</p>
        </div>
      `,
    });
  },

  sendPasswordResetEmail(email, token) {
    const link = `${config.appUrl}/login?resetToken=${token}`;
    return this.sendEmail({
      to: email,
      subject: 'ProjNaN Password Reset Request',
      text: `Reset your password (valid for 1 hour) using token: ${token} or open: ${link}`,
      html: `
        <div style="font-family: sans-serif; max-width: 520px; margin: 0 auto; padding: 24px; background: #0d0e13; color: #f8fafc; border-radius: 12px; border: 1px solid #262934;">
          <h2 style="margin: 0 0 12px; color: #ffffff;">PROJ<span style="color: #f43f5e;">NaN.</span></h2>
          <p style="color: #cbd5e1; line-height: 1.6;">Use this reset token (valid for 1 hour) to set a new password:</p>
          <div style="padding: 12px; background: #161925; border: 1px solid #262934; border-radius: 8px; font-family: monospace; color: #a78bfa; word-break: break-all;">${token}</div>
        </div>
      `,
    });
  },
};
