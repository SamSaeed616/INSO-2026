import nodemailer from 'nodemailer';
import { env } from '../env.js';

export interface OutboundEmail {
  to: string;
  subject: string;
  text: string;
}

export interface EmailAdapter {
  kind: 'console' | 'smtp' | 'resend';
  send(message: OutboundEmail): Promise<void>;
}

class ConsoleEmail implements EmailAdapter {
  kind = 'console' as const;
  async send(message: OutboundEmail): Promise<void> {
    if (env.isProd) {
      console.info(`[email] suppressed in production console driver to=${message.to} subject=${message.subject}`);
      return;
    }
    console.info(`----- email (${message.to}) -----\n${message.subject}\n${message.text}\n-----`);
  }
}

class SmtpEmail implements EmailAdapter {
  kind = 'smtp' as const;
  async send(message: OutboundEmail): Promise<void> {
    if (!env.SMTP_URL) throw new Error('SMTP_URL missing');
    const transport = nodemailer.createTransport(env.SMTP_URL);
    await transport.sendMail({ from: env.EMAIL_FROM, to: message.to, subject: message.subject, text: message.text });
  }
}

class ResendEmail implements EmailAdapter {
  kind = 'resend' as const;
  async send(message: OutboundEmail): Promise<void> {
    if (!env.RESEND_API_KEY) throw new Error('RESEND_API_KEY missing');
    const res = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: { Authorization: `Bearer ${env.RESEND_API_KEY}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ from: env.EMAIL_FROM, to: [message.to], subject: message.subject, text: message.text }),
    });
    if (!res.ok) throw new Error(`RESEND_${res.status}`);
  }
}

export function createEmail(): EmailAdapter {
  if (env.EMAIL_DRIVER === 'smtp') return new SmtpEmail();
  if (env.EMAIL_DRIVER === 'resend') return new ResendEmail();
  return new ConsoleEmail();
}
