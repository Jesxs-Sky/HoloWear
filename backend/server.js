const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');
require('dotenv').config();

const app = express();

// Middlewares base
app.use(cors());
app.use(express.json());

// Ruta de verificación del servidor
app.get('/', (req, res) => {
  res.json({
    success: true,
    message: 'Servidor backend de HoloWear en línea 🧵✨'
  });
});

// Rutas de la API
app.use('/api/auth', require('./routes/authRoutes'));
app.use('/api/projects', require('./routes/projectRoutes'));
app.use('/api/orders', require('./routes/orderRoutes'));

// Conexión a MongoDB (Docker) y arranque del servidor
const PORT = process.env.PORT || 5000;
const MONGO_URI =
  process.env.MONGO_URI || 'mongodb://localhost:27017/holowear_db';

mongoose
  .connect(MONGO_URI)
  .then(() => {
    console.log('¡Conectado exitosamente a MongoDB (Docker)! 🚀');
    app.listen(PORT, () => {
      console.log(`Servidor de desarrollo corriendo en el puerto ${PORT}`);
    });
  })
  .catch((err) => {
    console.error('Error conectando a MongoDB:', err.message);
  });