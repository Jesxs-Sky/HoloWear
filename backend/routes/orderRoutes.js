const express = require('express');
const router = express.Router();
const authMiddleware = require('../middleware/authMiddleware');
const {
  getWorkshops,
  getMyWorkshopStatus,
  updateWorkshopAvailability,
  getOrders,
  createOrder,
  updateOrderStatus
} = require('../controllers/orderController');

router.get('/workshops', getWorkshops);
router.get('/workshops/me', authMiddleware, getMyWorkshopStatus);
router.patch('/workshops/availability', authMiddleware, updateWorkshopAvailability);
router.get('/', authMiddleware, getOrders);
router.post('/', authMiddleware, createOrder);
router.patch('/:id/status', authMiddleware, updateOrderStatus);

module.exports = router;