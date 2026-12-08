import { Router } from 'express';
import { TaskController } from '../controllers/taskController';
import { authenticateJwt } from '../middleware/authMiddleware';
import { validateBody, validateQuery } from '../middleware/validateMiddleware';
import {
  calendarQuerySchema,
  createMeetingSchema,
  createTaskSchema,
  updateTaskSchema,
} from '../schemas/taskSchemas';

export function createTaskRoutes(controller: TaskController): Router {
  const router = Router();

  router.get(
    '/calendar',
    authenticateJwt,
    validateQuery(calendarQuerySchema),
    controller.getCalendar
  );

  router.post(
    '/tasks',
    authenticateJwt,
    validateBody(createTaskSchema),
    controller.createTask
  );

  router.post(
    '/meetings',
    authenticateJwt,
    validateBody(createMeetingSchema),
    controller.createMeeting
  );

  router.get('/tasks/:id', authenticateJwt, controller.getTaskById);

  router.patch(
    '/tasks/:id',
    authenticateJwt,
    validateBody(updateTaskSchema),
    controller.updateTask
  );

  router.delete('/tasks/:id', authenticateJwt, controller.deleteTask);

  return router;
}
