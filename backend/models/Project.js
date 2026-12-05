const mongoose = require('mongoose');

const projectSchema = new mongoose.Schema({
  creatorId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true
  },
  folio: {
    type: String,
    trim: true
  },
  name: {
    type: String,
    required: true,
    trim: true
  },
  status: {
    type: String,
    enum: ['draft', 'completed', 'Borrador', 'Terminado'],
    default: 'draft'
  },
  arScan: {
    detectedMaterial: { type: String, default: 'Mezclilla' },
    threadColor: { type: String, default: 'Índigo' },
    rescuedPercentage: { type: Number, default: 85 },
    waterSavedLiters: { type: Number, default: 2100 },
    scrapHint: { type: String, default: '' }
  },
  recycledFabricPercentage: {
    type: Number,
    default: 85
  },
  createdAt: {
    type: Date,
    default: Date.now
  }
});

module.exports = mongoose.model('Project', projectSchema);