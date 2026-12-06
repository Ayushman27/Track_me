require('dotenv').config();
const nodemailer = require('nodemailer');

async function testConnection() {
  const host = process.env.EMAIL_HOST || 'smtp-relay.brevo.com';
  const port = Number(process.env.EMAIL_PORT) || 587;
  const user = process.env.EMAIL_USER;
  
  // Strip quotes if they exist just for testing
  let rawPass = process.env.EMAIL_APP_PASSWORD || '';
  if (rawPass.startsWith('"') && rawPass.endsWith('"')) {
    rawPass = rawPass.slice(1, -1);
  }
  const pass = rawPass.replace(/\s+/g, '');

  console.log('Testing connection to:', host, 'on port:', port);
  console.log('User:', user);
  
  const transporter = nodemailer.createTransport({
    host,
    port,
    secure: port === 465,
    auth: {
      user,
      pass,
    },
  });

  try {
    console.log('Verifying connection...');
    await transporter.verify();
    console.log('✅ Connection successful! Credentials are correct.');
  } catch (error) {
    console.error('❌ Connection failed:', error.message);
  }
}

testConnection();
