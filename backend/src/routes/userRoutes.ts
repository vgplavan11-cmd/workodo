import { Router } from 'express';
import { UserController } from '../controllers/userController';
import { authenticateJwt, requireRole } from '../middleware/authMiddleware';
import { validateBody } from '../middleware/validateMiddleware';
import { createUserSchema, updateUserSchema } from '../schemas/userSchemas';

export function createUserRoutes(controller: UserController): Router {
  const router = Router();

  router.use('/users', authenticateJwt, requireRole('TEAM_LEAD'));
  router.get('/users', controller.listUsers);
  router.post('/users', validateBody(createUserSchema), controller.createUser);
  router.patch('/users/:id', validateBody(updateUserSchema), controller.updateUser);
  router.delete('/users/:id', controller.deleteUser);

  return router;
}
