import { Router } from 'express';
import { TaskController } from '../controllers/taskController';
import { authenticateJwt, requireRole } from '../middleware/authMiddleware';
import { validateQuery } from '../middleware/validateMiddleware';
import { teamAssignedQuerySchema } from '../schemas/taskSchemas';

export function createTeamRoutes(controller: TaskController): Router {
  const router = Router();

  router.get(
    '/team/assigned',
    authenticateJwt,
    requireRole('TEAM_LEAD'),
    validateQuery(teamAssignedQuerySchema),
    controller.getTeamAssigned
  );

  return router;
}
