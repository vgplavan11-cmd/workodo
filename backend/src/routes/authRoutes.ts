import { Router } from 'express';
import { AuthController } from '../controllers/authController';
import { authenticateJwt } from '../middleware/authMiddleware';
import { validateBody } from '../middleware/validateMiddleware';
import { loginSchema } from '../schemas/authSchemas';

export function createAuthRoutes(controller: AuthController): Router {
  const router = Router();

  router.post('/auth/login', validateBody(loginSchema), controller.login);
  router.get('/me', authenticateJwt, controller.me);

  return router;
}
