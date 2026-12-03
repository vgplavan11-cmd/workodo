import { NextFunction, Request, Response } from 'express';
import { AuthService } from '../services/authService';
import { LoginInput } from '../schemas/authSchemas';

export class AuthController {
  constructor(private readonly authService: AuthService) {}

  login = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const result = await this.authService.login(req.body as LoginInput);
      res.status(200).json(result);
    } catch (err) {
      next(err);
    }
  };

  me = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const user = await this.authService.getMe(req.user!.userId);
      res.status(200).json({ user });
    } catch (err) {
      next(err);
    }
  };
}
