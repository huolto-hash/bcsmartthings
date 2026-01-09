import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/employee_service.dart';
import '../../../core/models/user_model.dart';

/// Henkilöstön hallintanäkymä.
class EmployeesScreen extends ConsumerWidget {
  const EmployeesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final canAdd = user != null && PermissionService.canAddEmployees(user.role);
    final employeeService = EmployeeService();

    return Scaffold(
      appBar: AppBar(title: const Text('Henkilöstö')),
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(
              onPressed: () => _showAddEmployeeDialog(context, ref),
              icon: const Icon(Icons.person_add),
              label: const Text('Uusi työntekijä'),
            )
          : null,
      body: FutureBuilder<List<User>>(
        future: user?.role == UserRole.superAdmin
            ? employeeService.getAllEmployees()
            : employeeService.getEmployeesByCompany(authState.company?.id ?? ''),
        builder: (context, snapshot) {
          if (user?.role == UserRole.employee) {
            return _buildInfoBox(context);
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Virhe: ${snapshot.error}'));
          }

          final employees = snapshot.data ?? [];

          if (employees.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.people, size: 64, color: AppColors.textSecondary),
                  const SizedBox(height: 16),
                  Text('Ei työntekijöitä', style: Theme.of(context).textTheme.titleMedium),
                  if (canAdd) ...[
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => _showAddEmployeeDialog(context, ref),
                      icon: const Icon(Icons.add),
                      label: const Text('Lisää työntekijä'),
                    ),
                  ],
                ],
              ),
            );
          }

          return Column(
            children: [
              if (user?.role == UserRole.employee) _buildInfoBox(context),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: employees.length,
                  itemBuilder: (context, index) {
                    final employee = employees[index];
                    return _buildEmployeeCard(context, employee, canAdd, ref);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoBox(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: AppColors.info.withValues(alpha: 0.1),
      child: Row(
        children: [
          const Icon(Icons.info, color: AppColors.info),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Näet vain oman yrityksesi työntekijät. Ota yhteyttä yrityksen ylläpitäjään lisätietoja varten.',
              style: TextStyle(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeCard(BuildContext context, User employee, bool canAdd, WidgetRef ref) {
    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.2),
          child: Text(employee.firstName.isNotEmpty ? employee.firstName[0] : '?', 
              style: const TextStyle(color: AppColors.primary)),
        ),
        title: Text(employee.fullName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(employee.email),
            Text(employee.role.displayName, style: const TextStyle(color: AppColors.textSecondary)),
          ],
        ),
        trailing: PopupMenuButton<String>(
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'view', child: Text('Näytä tiedot')),
            if (canAdd) ...[
              const PopupMenuItem(value: 'edit', child: Text('Muokkaa')),
              const PopupMenuItem(value: 'permissions', child: Text('Käyttöoikeudet')),
              PopupMenuItem(
                value: 'status',
                child: Text(employee.isActive ? 'Poista käytöstä' : 'Aktivoi'),
              ),
              const PopupMenuItem(value: 'delete', child: Text('Poista')),
            ],
          ],
          onSelected: (value) async {
            switch (value) {
              case 'edit':
                _showEditEmployeeDialog(context, employee, ref);
                break;
              case 'permissions':
                _showPermissionsDialog(context, employee, ref);
                break;
              case 'status':
                final employeeService = EmployeeService();
                await employeeService.updateEmployee(employee.id, {'isActive': !employee.isActive});
                break;
              case 'delete':
                _showDeleteConfirmation(context, employee, ref);
                break;
            }
          },
        ),
        onTap: () {},
      ),
    );
  }

  void _showAddEmployeeDialog(BuildContext context, WidgetRef ref) {
    final firstNameController = TextEditingController();
    final emailController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    UserRole selectedRole = UserRole.employee;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Uusi työntekijä'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: firstNameController,
                decoration: const InputDecoration(labelText: 'Etunimi'),
                validator: (value) => value!.isEmpty ? 'Syötä etunimi' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Sähköposti'),
                keyboardType: TextInputType.emailAddress,
                validator: (value) => value!.isEmpty ? 'Syötä sähköposti' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<UserRole>(
                value: selectedRole,
                items: UserRole.values.map((role) {
                  return DropdownMenuItem(value: role, child: Text(role.displayName));
                }).toList(),
                onChanged: (value) => selectedRole = value!,
                decoration: const InputDecoration(labelText: 'Rooli'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final employeeService = EmployeeService();
                final authState = ref.read(authProvider);
                final newEmployee = User(
                  id: '', // Firestore generates ID
                  email: emailController.text,
                  firstName: firstNameController.text,
                  lastName: '',
                  role: selectedRole,
                  companyId: authState.company?.id ?? '',
                  isActive: true,
                );
                await employeeService.createEmployee(newEmployee);
                if (context.mounted) context.pop();
              }
            },
            child: const Text('Lisää'),
          ),
        ],
      ),
    );
  }

  void _showEditEmployeeDialog(BuildContext context, User employee, WidgetRef ref) {
    final firstNameController = TextEditingController(text: employee.firstName);
    final lastNameController = TextEditingController(text: employee.lastName);
    final emailController = TextEditingController(text: employee.email);
    final formKey = GlobalKey<FormState>();
    UserRole selectedRole = employee.role;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Muokkaa työntekijää'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: firstNameController,
                decoration: const InputDecoration(labelText: 'Etunimi'),
                validator: (value) => value!.isEmpty ? 'Syötä etunimi' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: lastNameController,
                decoration: const InputDecoration(labelText: 'Sukunimi'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Sähköposti'),
                keyboardType: TextInputType.emailAddress,
                validator: (value) => value!.isEmpty ? 'Syötä sähköposti' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<UserRole>(
                value: selectedRole,
                items: UserRole.values.map((role) {
                  return DropdownMenuItem(value: role, child: Text(role.displayName));
                }).toList(),
                onChanged: (value) => selectedRole = value!,
                decoration: const InputDecoration(labelText: 'Rooli'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final employeeService = EmployeeService();
                await employeeService.updateEmployee(employee.id, {
                  'firstName': firstNameController.text,
                  'lastName': lastNameController.text,
                  'email': emailController.text,
                  'role': selectedRole.name,
                });
                if (context.mounted) context.pop();
              }
            },
            child: const Text('Tallenna'),
          ),
        ],
      ),
    );
  }

  void _showPermissionsDialog(BuildContext context, User employee, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Käyttöoikeudet: ${employee.fullName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Nykyinen rooli: ${employee.role.displayName}', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            Text(employee.role.description, style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Sulje')),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, User employee, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Poista työntekijä'),
        content: Text('Haluatko varmasti poistaa työntekijän "${employee.fullName}"?'),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            style: FilledButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () async {
              final employeeService = EmployeeService();
              await employeeService.deleteEmployee(employee.id);
              if (context.mounted) context.pop();
            },
            child: const Text('Poista'),
          ),
        ],
      ),
    );
  }
}
