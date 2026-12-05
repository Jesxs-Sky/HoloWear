const mongoose = require('mongoose');

const orderSchema = new mongoose.Schema({
  folio: {
    type: String,
    trim: true
  },
  clientId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true
  },
  workshopId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    default: null
  },
  projectId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'Project',
    default: null
  },
  garmentTitle: {
    type: String,
    required: true,
    trim: true
  },
  clientName: {
    type: String,
    trim: true
  },
  workshopName: {
    type: String,
    required: true,
    trim: true
  },
  agreedPrice: {
    type: Number,
    required: true,
    default: 520
  },
  orderStatus: {
    type: String,
    enum: ['quoting', 'accepted', 'cutting', 'sewing', 'ready', 'delivered'],
    default: 'cutting'
  },
  finalEvidence: {
    afterPhotoUrl: String,
    deliveryNotes: String,
    deliveredAt: Date
  },
  showInLookbook: {
    type: Boolean,
    default: false
  },
  estimatedDeliveryDate: Date,
  createdAt: {
    type: Date,
    default: Date.now
  }
});

module.exports = mongoose.model('Order', orderSchema);