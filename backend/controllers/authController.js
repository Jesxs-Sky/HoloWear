const crypto = require('crypto');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const nodemailer = require('nodemailer');
const User = require('../models/User');

// Genera código numérico seguro de 6 dígitos
const generateOtpCode = () => crypto.randomInt(100000, 1000000).toString();

// Genera token JWT válido por 7 días
const signToken = (user) => {
  return jwt.sign(
    { id: user._id, role: user.role, email: user.email },
    process.env.JWT_SECRET || 'holowear_dev_secret',
    { expiresIn: '7d' }
  );
};

// Envía el correo OTP o lo muestra en consola si no hay SMTP configurado
const sendOtpEmail = async (toEmail, code, isPasswordReset = false) => {
  const subject = isPasswordReset
    ? 'HoloWear · Código para restablecer tu contraseña'
    : 'HoloWear · Verifica tu correo electrónico';

  const html = `
    <div style="font-family: Arial, sans-serif; max-width: 460px; margin: auto; padding: 24px; border: 1px solid #D6E4F5; border-radius: 14px;">
      <h2 style="color: #0A1628; margin-bottom: 8px;">HoloWear</h2>
      <p style="color: #526077; font-size: 14px; line-height: 1.5;">
        ${isPasswordReset
          ? 'Recibimos una solicitud para restablecer tu contraseña. Usa el siguiente código de verificación:'
          : 'Gracias por unirte a HoloWear. Ingresa este código en la aplicación para activar tu cuenta:'}
      </p>
      <div style="background: #F6F9FC; border: 1px solid #D6E4F5; border-radius: 10px; padding: 16px; text-align: center; margin: 20px 0;">
        <span style="font-size: 28px; font-weight: bold; letter-spacing: 6px; color: #1D4ED8;">${code}</span>
      </div>
      <p style="color: #7C8BA1; font-size: 12px;">Este código expira en 10 minutos. Si no solicitaste esta acción, ignora este mensaje.</p>
    </div>
  `;

  if (process.env.EMAIL_USER && process.env.EMAIL_PASS) {
    const transporter = nodemailer.createTransport({
      service: 'gmail',
      auth: {
        user: process.env.EMAIL_USER,
        pass: process.env.EMAIL_PASS
      }
    });

    await transporter.sendMail({
      from: `"HoloWear" <${process.env.EMAIL_USER}>`,
      to: toEmail,
      subject,
      html
    });
  } else {
    console.log('\n========================================');
    console.log(`📧 [MODO DEV - OTP PARA ${toEmail}]`);
    console.log(`🔑 CÓDIGO DE VERIFICACIÓN: ${code}`);
    console.log('========================================\n');
  }
};

// 1. POST /api/auth/register
exports.register = async (req, res) => {
  try {
    const { fullName, email, password, role, city, phone, workshopProfile } = req.body;

    if (!fullName || !email || !password || !city) {
      return res.status(400).json({
        success: false,
        message: 'Por favor completa nombre, correo, contraseña y ciudad.'
      });
    }

    const passwordRegex = /^(?=.*[A-Za-z])(?=.*\d).{8,}$/;
    if (!passwordRegex.test(password)) {
      return res.status(400).json({
        success: false,
        message: 'La contraseña debe tener al menos 8 caracteres, letras y números.'
      });
    }

    const normalizedEmail = email.toLowerCase().trim();
    const existingUser = await User.findOne({ email: normalizedEmail });

    if (existingUser && existingUser.isVerified) {
      return res.status(409).json({
        success: false,
        message: 'Este correo ya está registrado y verificado. Inicia sesión.'
      });
    }

    const salt = await bcrypt.genSalt(10);
    const passwordHash = await bcrypt.hash(password, salt);

    const otpCode = generateOtpCode();
    const otpCodeHash = await bcrypt.hash(otpCode, salt);
    const otpExpiresAt = new Date(Date.now() + 10 * 60 * 1000); // 10 minutos

    const userData = {
      fullName: fullName.trim(),
      email: normalizedEmail,
      passwordHash,
      role: ['creator', 'workshop', 'client'].includes(role) ? role : 'creator',
      city: city.trim(),
      phone: phone ? phone.trim() : undefined,
      workshopProfile: role === 'workshop' ? workshopProfile : undefined,
      isVerified: false,
      otpCodeHash,
      otpExpiresAt
    };

    if (existingUser) {
      // Actualiza el registro previo que quedó sin verificar
      Object.assign(existingUser, userData);
      await existingUser.save();
    } else {
      await User.create(userData);
    }

    await sendOtpEmail(normalizedEmail, otpCode, false);

    res.status(201).json({
      success: true,
      message: 'Cuenta creada. Revisa tu correo para obtener el código de 6 dígitos.',
      email: normalizedEmail
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// 2. POST /api/auth/verify-email
exports.verifyEmail = async (req, res) => {
  try {
    const { email, otpCode } = req.body;

    if (!email || !otpCode) {
      return res.status(400).json({
        success: false,
        message: 'Correo y código de 6 dígitos son obligatorios.'
      });
    }

    const user = await User.findOne({ email: email.toLowerCase().trim() });
    if (!user) {
      return res.status(404).json({ success: false, message: 'Usuario no encontrado.' });
    }

    if (user.isVerified) {
      return res.status(400).json({ success: false, message: 'Esta cuenta ya estaba verificada.' });
    }

    if (!user.otpCodeHash || !user.otpExpiresAt || user.otpExpiresAt < new Date()) {
      return res.status(400).json({
        success: false,
        message: 'El código ha expirado. Solicita uno nuevo.'
      });
    }

    const isMatch = await bcrypt.compare(otpCode.trim(), user.otpCodeHash);
    if (!isMatch) {
      return res.status(400).json({ success: false, message: 'El código ingresado es incorrecto.' });
    }

    user.isVerified = true;
    user.otpCodeHash = null;
    user.otpExpiresAt = null;
    await user.save();

    const token = signToken(user);

    res.status(200).json({
      success: true,
      message: 'Correo verificado con éxito.',
      token,
      user: {
        id: user._id,
        fullName: user.fullName,
        email: user.email,
        role: user.role,
        city: user.city,
        phone: user.phone,
        workshopProfile: user.workshopProfile
      }
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// 3. POST /api/auth/resend-otp
exports.resendOtp = async (req, res) => {
  try {
    const { email, isPasswordReset } = req.body;
    if (!email) {
      return res.status(400).json({ success: false, message: 'El correo es obligatorio.' });
    }

    const user = await User.findOne({ email: email.toLowerCase().trim() });
    if (!user) {
      return res.status(404).json({ success: false, message: 'No existe una cuenta con ese correo.' });
    }

    const salt = await bcrypt.genSalt(10);
    const otpCode = generateOtpCode();
    user.otpCodeHash = await bcrypt.hash(otpCode, salt);
    user.otpExpiresAt = new Date(Date.now() + 10 * 60 * 1000);
    await user.save();

    await sendOtpEmail(user.email, otpCode, Boolean(isPasswordReset));

    res.status(200).json({
      success: true,
      message: 'Nuevo código enviado correctamente.'
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// 4. POST /api/auth/login
exports.login = async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Ingresa tu correo y contraseña.'
      });
    }

    const user = await User.findOne({ email: email.toLowerCase().trim() });
    if (!user) {
      return res.status(401).json({
        success: false,
        message: 'Correo o contraseña incorrectos.'
      });
    }

    const isPasswordValid = await bcrypt.compare(password, user.passwordHash);
    if (!isPasswordValid) {
      return res.status(401).json({
        success: false,
        message: 'Correo o contraseña incorrectos.'
      });
    }

    if (!user.isVerified) {
      // Genera un código fresco para que pueda verificar su cuenta de inmediato
      const salt = await bcrypt.genSalt(10);
      const otpCode = generateOtpCode();
      user.otpCodeHash = await bcrypt.hash(otpCode, salt);
      user.otpExpiresAt = new Date(Date.now() + 10 * 60 * 1000);
      await user.save();
      await sendOtpEmail(user.email, otpCode, false);

      return res.status(403).json({
        success: false,
        needsVerification: true,
        email: user.email,
        message: 'Tu cuenta aún no está verificada. Te enviamos un nuevo código de 6 dígitos.'
      });
    }

    const token = signToken(user);

    res.status(200).json({
      success: true,
      message: 'Inicio de sesión exitoso.',
      token,
      user: {
        id: user._id,
        fullName: user.fullName,
        email: user.email,
        role: user.role,
        city: user.city,
        phone: user.phone,
        workshopProfile: user.workshopProfile
      }
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// 5. POST /api/auth/forgot-password
exports.forgotPassword = async (req, res) => {
  try {
    const { email } = req.body;
    if (!email) {
      return res.status(400).json({ success: false, message: 'Ingresa tu correo electrónico.' });
    }

    const user = await User.findOne({ email: email.toLowerCase().trim() });
    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'No encontramos ninguna cuenta asociada a este correo.'
      });
    }

    const salt = await bcrypt.genSalt(10);
    const otpCode = generateOtpCode();
    user.otpCodeHash = await bcrypt.hash(otpCode, salt);
    user.otpExpiresAt = new Date(Date.now() + 10 * 60 * 1000);
    await user.save();

    await sendOtpEmail(user.email, otpCode, true);

    res.status(200).json({
      success: true,
      message: 'Código de recuperación enviado a tu correo.'
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// 6. POST /api/auth/reset-password
exports.resetPassword = async (req, res) => {
  try {
    const { email, otpCode, newPassword } = req.body;

    if (!email || !otpCode || !newPassword) {
      return res.status(400).json({
        success: false,
        message: 'Correo, código y nueva contraseña son obligatorios.'
      });
    }

    const passwordRegex = /^(?=.*[A-Za-z])(?=.*\d).{8,}$/;
    if (!passwordRegex.test(newPassword)) {
      return res.status(400).json({
        success: false,
        message: 'La nueva contraseña debe tener mín. 8 caracteres, letras y números.'
      });
    }

    const user = await User.findOne({ email: email.toLowerCase().trim() });
    if (!user) {
      return res.status(404).json({ success: false, message: 'Usuario no encontrado.' });
    }

    if (!user.otpCodeHash || !user.otpExpiresAt || user.otpExpiresAt < new Date()) {
      return res.status(400).json({
        success: false,
        message: 'El código ha expirado. Solicita uno nuevo.'
      });
    }

    const isMatch = await bcrypt.compare(otpCode.trim(), user.otpCodeHash);
    if (!isMatch) {
      return res.status(400).json({ success: false, message: 'El código ingresado es incorrecto.' });
    }

    const salt = await bcrypt.genSalt(10);
    user.passwordHash = await bcrypt.hash(newPassword, salt);
    user.isVerified = true;
    user.otpCodeHash = null;
    user.otpExpiresAt = null;
    await user.save();

    res.status(200).json({
      success: true,
      message: 'Contraseña actualizada correctamente.'
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};