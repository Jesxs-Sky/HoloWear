const Project = require('../models/Project');

// GET /api/projects -> Lista los proyectos del creador autenticado
exports.getMyProjects = async (req, res) => {
  try {
    const projects = await Project.find({ creatorId: req.user.id }).sort({
      createdAt: -1
    });

    res.status(200).json({
      success: true,
      projects
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// POST /api/projects -> Guarda un nuevo escaneo AR en MongoDB
exports.createProject = async (req, res) => {
  try {
    const { folio, name, status, arScan, recycledFabricPercentage } = req.body;

    if (!name) {
      return res.status(400).json({
        success: false,
        message: 'El nombre del proyecto es obligatorio.'
      });
    }

    const rescued =
      arScan?.rescuedPercentage ?? recycledFabricPercentage ?? 85;

    const newProject = await Project.create({
      creatorId: req.user.id,
      folio: folio || `HW-${Math.floor(100 + Math.random() * 900)}`,
      name: name.trim(),
      status: status || 'draft',
      arScan: {
        detectedMaterial: arScan?.detectedMaterial || 'Mezclilla',
        threadColor: arScan?.threadColor || 'Índigo',
        rescuedPercentage: rescued,
        waterSavedLiters: arScan?.waterSavedLiters ?? 2100,
        scrapHint: arScan?.scrapHint || ''
      },
      recycledFabricPercentage: rescued
    });

    res.status(201).json({
      success: true,
      message: 'Proyecto guardado en MongoDB.',
      project: newProject
    });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// PATCH /api/projects/:id -> Actualiza estado o métricas de un proyecto
exports.updateProject = async (req, res) => {
  try {
    const project = await Project.findOneAndUpdate(
      { _id: req.params.id, creatorId: req.user.id },
      { $set: req.body },
      { new: true }
    );

    if (!project) {
      return res.status(404).json({
        success: false,
        message: 'Proyecto no encontrado.'
      });
    }

    res.status(200).json({ success: true, project });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// DELETE /api/projects/:id -> Elimina un proyecto
exports.deleteProject = async (req, res) => {
  try {
    const deleted = await Project.findOneAndDelete({
      _id: req.params.id,
      creatorId: req.user.id
    });

    if (!deleted) {
      return res.status(404).json({
        success: false,
        message: 'Proyecto no encontrado.'
      });
    }

    res.status(200).json({ success: true, message: 'Proyecto eliminado.' });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};