import 'package:go_router/go_router.dart';

import '../features/canvas/presentation/modelling_workspace_screen.dart';
import '../features/projects/presentation/project_browser_screen.dart';
import '../features/projects/presentation/new_project_screen.dart';
import '../features/projects/presentation/project_dashboard_screen.dart';

final GoRouter appRouter = GoRouter(
  routes: <GoRoute>[
    GoRoute(
      path: '/',
      builder: (context, state) => const ProjectBrowserScreen(),
    ),
    GoRoute(
      path: '/project/new',
      builder: (context, state) => const NewProjectScreen(),
    ),
    GoRoute(
      path: '/project/:id',
      builder: (context, state) => ProjectDashboardScreen(
        projectId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/project/:id/workspace',
      builder: (context, state) => ModellingWorkspaceScreen(
        projectId: state.pathParameters['id']!,
      ),
    ),
  ],
);
