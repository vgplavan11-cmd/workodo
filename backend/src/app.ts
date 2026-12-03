import cors from 'cors';
import express, { Express } from 'express';
import helmet from 'helmet';
import { env } from './config/env';
import { AuthController } from './controllers/authController';
import { TaskController } from './controllers/taskController';
import { UserController } from './controllers/userController';
import { errorHandler } from './middleware/errorMiddleware';
import { MongoTaskRepository } from './repositories/mongoTaskRepository';
import { MongoUserRepository } from './repositories/mongoUserRepository';
import { DynamoTaskRepository, ITaskRepository } from './repositories/taskRepository';
import { DynamoUserRepository, IUserRepository } from './repositories/userRepository';
import { createAuthRoutes } from './routes/authRoutes';
import { createTaskRoutes } from './routes/taskRoutes';
import { createTeamRoutes } from './routes/teamRoutes';
import { createUserRoutes } from './routes/userRoutes';
import { AuthService } from './services/authService';
import { TaskService } from './services/taskService';
import { UserService } from './services/userService';

export interface AppDependencies {
  userRepo?: IUserRepository;
  taskRepo?: ITaskRepository;
}

export function createApp(deps: AppDependencies = {}): Express {
  const app = express();

  app.use(helmet());
  app.use(cors());
  app.use(express.json());

  app.get('/health', (_req, res) => {
    res.status(200).json({ status: 'ok' });
  });

  const userRepo =
    deps.userRepo ??
    (env.DB_PROVIDER === 'mongodb' ? new MongoUserRepository() : new DynamoUserRepository());
  const taskRepo =
    deps.taskRepo ??
    (env.DB_PROVIDER === 'mongodb' ? new MongoTaskRepository() : new DynamoTaskRepository());

  const authService = new AuthService(userRepo);
  const userService = new UserService(userRepo);
  const taskService = new TaskService(taskRepo, userRepo);

  const authController = new AuthController(authService);
  const userController = new UserController(userService);
  const taskController = new TaskController(taskService);

  app.use(createAuthRoutes(authController));
  app.use(createUserRoutes(userController));
  app.use(createTaskRoutes(taskController));
  app.use(createTeamRoutes(taskController));

  app.use((_req, res) => {
    res.status(404).json({
      error: {
        code: 'NOT_FOUND',
        message: 'Route not found',
      },
    });
  });

  app.use(errorHandler);

  return app;
}
