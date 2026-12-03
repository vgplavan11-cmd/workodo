import { Router } from 'express';
import { AuthController } from '../controllers/authController';
import { authenticateJwt } from '../middleware/authMiddleware';
import { validateBody } from '../middleware/validateMiddleware';
import { loginSchema, registerLeadSchema } from '../schemas/authSchemas';

export function createAuthRoutes(controller: AuthController): Router {
  const router = Router();

  router.post('/auth/login', validateBody(loginSchema), controller.login);
  router.post('/auth/register-lead', validateBody(registerLeadSchema), controller.registerLead);
  router.get('/me', authenticateJwt, controller.me);

  return router;
}
