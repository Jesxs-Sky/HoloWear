const express = require('express');
const router = express.Router();
const authMiddleware = require('../middleware/authMiddleware');
const {
  getWorkshops,
  getOrders,
  createOrder,
  updateOrderStatus
} = require('../controllers/orderController');

router.get('/workshops', getWorkshops);
router.get('/', authMiddleware, getOrders);
router.post('/', authMiddleware, createOrder);
router.patch('/:id/status', authMiddleware, updateOrderStatus);

module.exports = router;