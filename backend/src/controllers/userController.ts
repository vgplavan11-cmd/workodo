import { NextFunction, Request, Response } from 'express';
import { CreateUserInput } from '../schemas/userSchemas';
import { UserService } from '../services/userService';

export class UserController {
  constructor(private readonly userService: UserService) {}

  listUsers = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const users = await this.userService.listUsers(req.user!);
      res.status(200).json({ users });
    } catch (err) {
      next(err);
    }
  };

  createUser = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const user = await this.userService.createUser(req.user!, req.body as CreateUserInput);
      res.status(201).json({ user });
    } catch (err) {
      next(err);
    }
  };
}
