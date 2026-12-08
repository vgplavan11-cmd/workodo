import { NextFunction, Request, Response } from 'express';
import {
  CalendarQuery,
  CreateMeetingInput,
  CreateTaskInput,
  TeamAssignedQuery,
  UpdateTaskInput,
} from '../schemas/taskSchemas';
import { TaskService } from '../services/taskService';

export class TaskController {
  constructor(private readonly taskService: TaskService) {}

  getCalendar = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { from, to } = res.locals.validatedQuery as CalendarQuery;
      const tasks = await this.taskService.getCalendarTasks(req.user!, from, to);
      res.status(200).json({ tasks });
    } catch (err) {
      next(err);
    }
  };

  getTeamAssigned = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { from, to, memberId } = res.locals.validatedQuery as TeamAssignedQuery;
      const tasks = await this.taskService.getTeamAssignedTasks(req.user!, from, to, memberId);
      res.status(200).json({ tasks });
    } catch (err) {
      next(err);
    }
  };

  getTaskById = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const task = await this.taskService.getTaskById(req.user!, req.params.id as string);
      res.status(200).json({ task });
    } catch (err) {
      next(err);
    }
  };

  createTask = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const task = await this.taskService.createTask(req.user!, req.body as CreateTaskInput);
      res.status(201).json({ task });
    } catch (err) {
      next(err);
    }
  };

  createMeeting = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const task = await this.taskService.createMeeting(req.user!, req.body as CreateMeetingInput);
      res.status(201).json({ task, meeting: task });
    } catch (err) {
      next(err);
    }
  };

  updateTask = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const task = await this.taskService.updateTask(
        req.user!,
        req.params.id as string,
        req.body as UpdateTaskInput
      );
      res.status(200).json({ task });
    } catch (err) {
      next(err);
    }
  };

  deleteTask = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      await this.taskService.deleteTask(req.user!, req.params.id as string);
      res.status(204).send();
    } catch (err) {
      next(err);
    }
  };
}
