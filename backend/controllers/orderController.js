const Order = require('../models/Order');
const User = require('../models/User');

// GET /api/orders/workshops -> Lista talleres reales disponibles en MongoDB
exports.getWorkshops = async (req, res) => {
  try {
    const workshops = await User.find({
      role: 'workshop',
      isVerified: true,
      'workshopProfile.isAvailable': { $ne: false }
    }).select('fullName city phone workshopProfile');

    const formatted = workshops.map((w) => ({
      id: w._id,
      name: w.workshopProfile?.workshopName || w.fullName,
      ownerName: w.fullName,
      city: w.city,
      phone: w.phone || '',
      specialty:
        w.workshopProfile?.specialties?.join(' · ') || 'Confección y arreglos',
      address: w.workshopProfile?.address || w.city,
      isAvailable: w.workshopProfile?.isAvailable ?? true,
      rating: w.workshopProfile?.rating ?? 5.0
    }));

    res.status(200).json({
      success: true,
      workshops: formatted
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// GET /api/orders/workshops/me -> Obtiene disponibilidad actual del taller autenticado
exports.getMyWorkshopStatus = async (req, res) => {
  try {
    const user = await User.findById(req.user.id).select('workshopProfile');
    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'Taller no encontrado.'
      });
    }

    res.status(200).json({
      success: true,
      isAvailable: user.workshopProfile?.isAvailable ?? true
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// PATCH /api/orders/workshops/availability -> Guarda disponibilidad del taller en MongoDB
exports.updateWorkshopAvailability = async (req, res) => {
  try {
    if (req.user.role !== 'workshop') {
      return res.status(403).json({
        success: false,
        message: 'Solo las cuentas de taller pueden cambiar su disponibilidad.'
      });
    }

    const isAvailable = Boolean(req.body.isAvailable);

    const updatedUser = await User.findByIdAndUpdate(
      req.user.id,
      { $set: { 'workshopProfile.isAvailable': isAvailable } },
      { new: true }
    ).select('workshopProfile');

    if (!updatedUser) {
      return res.status(404).json({
        success: false,
        message: 'Taller no encontrado.'
      });
    }

    res.status(200).json({
      success: true,
      message: isAvailable
        ? 'Taller visible y recibiendo pedidos.'
        : 'Agenda llena: taller oculto del directorio.',
      isAvailable: updatedUser.workshopProfile?.isAvailable ?? isAvailable
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// GET /api/orders -> Lista órdenes según el rol del usuario autenticado
exports.getOrders = async (req, res) => {
  try {
    let filter = {};
    if (req.user.role === 'workshop') {
      filter = {
        $or: [{ workshopId: req.user.id }, { workshopId: null }]
      };
    } else if (req.user.role === 'client' || req.user.role === 'creator') {
      filter = { clientId: req.user.id };
    }

    const orders = await Order.find(filter).sort({ createdAt: -1 });

    res.status(200).json({
      success: true,
      orders
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// POST /api/orders -> Crea una nueva solicitud de confección
exports.createOrder = async (req, res) => {
  try {
    const {
      folio,
      workshopId,
      projectId,
      garmentTitle,
      clientName,
      workshopName,
      agreedPrice
    } = req.body;

    if (!garmentTitle || !workshopName) {
      return res.status(400).json({
        success: false,
        message: 'La prenda y el taller son obligatorios.'
      });
    }

    const clientUser = await User.findById(req.user.id).select('fullName');

    const newOrder = await Order.create({
      folio: folio || `ORD-${Math.floor(105 + Math.random() * 890)}`,
      clientId: req.user.id,
      workshopId: workshopId || null,
      projectId: projectId || null,
      garmentTitle: garmentTitle.trim(),
      clientName: clientName || clientUser?.fullName || 'Cliente HoloWear',
      workshopName: workshopName.trim(),
      agreedPrice: Number(agreedPrice) || 520,
      orderStatus: 'cutting'
    });

    res.status(201).json({
      success: true,
      message: 'Solicitud enviada al taller.',
      order: newOrder
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// PATCH /api/orders/:id/status -> El taller avanza la etapa de confección
exports.updateOrderStatus = async (req, res) => {
  try {
    const { orderStatus } = req.body;
    const validStatuses = [
      'quoting',
      'accepted',
      'cutting',
      'sewing',
      'ready',
      'delivered'
    ];

    if (!validStatuses.includes(orderStatus)) {
      return res.status(400).json({
        success: false,
        message: 'Estado de orden no válido.'
      });
    }

    const order = await Order.findByIdAndUpdate(
      req.params.id,
      { $set: { orderStatus } },
      { new: true }
    );

    if (!order) {
      return res.status(404).json({
        success: false,
        message: 'Orden no encontrada.'
      });
    }

    res.status(200).json({
      success: true,
      message: 'Estado de orden actualizado.',
      order
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};