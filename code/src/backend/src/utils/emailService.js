import { config } from '../config/env.js';

/**
 * Transactional email dispatcher.
 * In development/test (or when SMTP_HOST is unset), logs the action cleanly without failing.
 */
export const emailService = {
  async sendEmail({ to, subject, text }) {
    if (config.smtp.host && config.nodeEnv !== 'test') {
      // Placeholder for SMTP transport integration when SMTP credentials are provided
      console.log(`[Email][SMTP:${config.smtp.host}] To: ${to} | Subject: ${subject}`);
      return { delivered: true, transport: 'smtp' };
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
      text: `Verify your email by opening: ${link}`,
    });
  },

  sendPasswordResetEmail(email, token) {
    const link = `${config.appUrl}/reset-password?token=${token}`;
    return this.sendEmail({
      to: email,
      subject: 'ProjNaN Password Reset Request',
      text: `Reset your password (valid for 1 hour) by opening: ${link}`,
    });
  },
};
