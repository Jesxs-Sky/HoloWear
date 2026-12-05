const express = require('express');
const router = express.Router();
const authMiddleware = require('../middleware/authMiddleware');
const {
  getMyProjects,
  createProject,
  updateProject,
  deleteProject
} = require('../controllers/projectController');

router.get('/', authMiddleware, getMyProjects);
router.post('/', authMiddleware, createProject);
router.post('/create', authMiddleware, createProject);
router.patch('/:id', authMiddleware, updateProject);
router.delete('/:id', authMiddleware, deleteProject);

module.exports = router;