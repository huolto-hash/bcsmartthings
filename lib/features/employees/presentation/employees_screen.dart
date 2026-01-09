import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/employee_service.dart';
import '../../../core/models/user_model.dart';

/// Henkilöstön hallintanäkymä.
/// Tukee työntekijöiden lisäämistä, muokkausta ja poistoa
/// käyttöoikeustarkistuksin (Super Admin → kaikki yritykset, Company Admin → oma yritys).
class EmployeesScreen extends ConsumerWidget {
  const EmployeesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final company = authState.company;
    final canAdd = user != null && PermissionService.canAddEmployees(user.role);
    final isSuperAdmin = user?.role == UserRole.superAdmin;
    final employeeService = EmployeeService();

    // Määritä näytettävät työntekijät käyttäjän roolin perusteella
    Future<List<User>> loadEmployees() async {
      if (user == null) return [];
      
      if (isSuperAdmin) {
        return employeeService.getAllEmployees();
      } else if (company != null) {
        return employeeService.getEmployeesByCompany(company.id);
      } else {
        return [];
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Henkilöstö'),
        actions: [
          if (isSuperAdmin && canAdd)
            IconButton(
              icon: const Icon(Icons.business),
              tooltip: 'Kaikki yritykset',
              onPressed: () {},
            ),
        ],
      ),
      floatingActionButton: canAdd
          ? FloatingActionButton.extended(
              onPressed: () => _showAddEmployeeDialog(context, ref, authState),
              icon: const Icon(Icons.person_add),
              label: const Text('Uusi työntekijä'),
            )
          : null,
      body: FutureBuilder<List<User>>(
        future: loadEmployees(),
        builder: (context, snapshot) {
          // Tavallinen työntekijä näkee vain inforuudun
          if (user?.role == UserRole.employee) {
            return _buildInfoBox(context);
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: AppColors.error),
                  const SizedBox(height: 16),
                  Text('Virhe: ${snapshot.error}'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => ref.refresh(authProvider),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Yritä uudelleen'),
                  ),
                ],
              ),
            );
          }

          final employees = snapshot.data ?? [];

          if (employees.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.people, size: 64, color: AppColors.textSecondary),
                  const SizedBox(height: 16),
                  Text(
                    'Ei työntekijöitä',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (canAdd) ...[
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => _showAddEmployeeDialog(context, ref, authState),
                      icon: const Icon(Icons.add),
                      label: const Text('Lisää työntekijä'),
                    ),
                  ],
                ],
              ),
            );
          }

          // Ryhmittele työntekijät yrityksen mukaan Super Admin -näkymässä
          if (isSuperAdmin) {
            return _buildGroupedEmployeeList(context, employees, canAdd, ref);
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
                    return _buildEmployeeCard(
                      context,
                      employee,
                      canAdd,
                      ref,
                      company?.id ?? '',
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Rakentaa ryhmitellyn listan Super Admin -näkymää varten.
  Widget _buildGroupedEmployeeList(
    BuildContext context,
    List<User> employees,
    bool canAdd,
    WidgetRef ref,
  ) {
    // Ryhmittele yrityksen mukaan
    final grouped = <String, List<User>>{};
    for (final employee in employees) {
      if (!grouped.containsKey(employee.companyId)) {
        grouped[employee.companyId] = [];
      }
      grouped[employee.companyId]!.add(employee);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: grouped.length,
      itemBuilder: (context, companyIndex) {
        final companyId = grouped.keys.elementAt(companyIndex);
        final companyEmployees = grouped[companyId]!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.business, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Yritys: $companyId',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${companyEmployees.length} työntekijää',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            ...companyEmployees.map((employee) => _buildEmployeeCard(
              context,
              employee,
              canAdd,
              ref,
              companyId,
            )),
            const Divider(height: 24),
          ],
        );
      },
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

  Widget _buildEmployeeCard(
    BuildContext context,
    User employee,
    bool canAdd,
    WidgetRef ref,
    String companyId,
  ) {
    final authState = ref.read(authProvider);
    final isOwnCompany = authState.company?.id == employee.companyId;

    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.2),
          child: Text(
            employee.firstName.isNotEmpty ? employee.firstName[0] : '?',
            style: const TextStyle(color: AppColors.primary),
          ),
        ),
        title: Row(
          children: [
            Expanded(child: Text(employee.fullName)),
            if (!employee.isActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Passiivinen',
                  style: TextStyle(fontSize: 10, color: AppColors.warning),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(employee.email),
            Row(
              children: [
                Text(employee.role.displayName, style: const TextStyle(color: AppColors.textSecondary)),
                if (authState.user?.role == UserRole.superAdmin && !isOwnCompany)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      '(Muu yritys)',
                      style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                    ),
                  ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'view', child: Text('Näytä tiedot')),
            if (canAdd && isOwnCompany) ...[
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
              case 'view':
                _showViewEmployeeDialog(context, employee);
                break;
              case 'edit':
                _showEditEmployeeDialog(context, employee, ref, companyId);
                break;
              case 'permissions':
                _showPermissionsDialog(context, employee, ref);
                break;
              case 'status':
                final employeeService = EmployeeService();
                await employeeService.toggleEmployeeStatus(
                  employee.id,
                  !employee.isActive,
                  updaterId: authState.user?.id ?? '',
                  updaterName: authState.user?.fullName ?? '',
                  companyId: companyId,
                );
                break;
              case 'delete':
                _showDeleteConfirmation(context, employee, ref, companyId);
                break;
            }
          },
        ),
        onTap: () => _showViewEmployeeDialog(context, employee),
      ),
    );
  }

  /// Lisää uusi työntekijä -dialogi.
  /// Super Admin voi valita yrityksen, muut lisäävät omaan yritykseensä.
  void _showAddEmployeeDialog(
    BuildContext context,
    WidgetRef ref,
    AuthState authState,
  ) {
    final firstNameController = TextEditingController();
    final lastNameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    UserRole selectedRole = UserRole.employee;
    String? selectedCompanyId;
    bool isLoading = false;

    final isSuperAdmin = authState.user?.role == UserRole.superAdmin;
    final ownCompanyId = authState.company?.id;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Uusi työntekijä'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSuperAdmin) ...[
                    // Super Admin valitsee yrityksen
                    DropdownButtonFormField<String>(
                      value: selectedCompanyId,
                      items: [
                        if (ownCompanyId != null)
                          DropdownMenuItem(
                            value: ownCompanyId,
                            child: const Text('Oma yritys'),
                          ),
                        // Tässä voisi ladata muut yritykset listasta
                      ],
                      onChanged: (value) => setState(() => selectedCompanyId = value),
                      decoration: const InputDecoration(
                        labelText: 'Yritys',
                        hintText: 'Valitse yritys',
                      ),
                      validator: (value) {
                        if (isSuperAdmin && value == null) {
                          return 'Valitse yritys';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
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
                    validator: (value) {
                      if (value!.isEmpty) return 'Syötä sähköposti';
                      if (!value.contains('@')) return 'Syötä kelvollinen sähköposti';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: phoneController,
                    decoration: const InputDecoration(labelText: 'Puhelin'),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<UserRole>(
                    value: selectedRole,
                    items: UserRole.values.map((role) {
                      return DropdownMenuItem(
                        value: role,
                        child: Text(role.displayName),
                      );
                    }).toList(),
                    onChanged: (value) => setState(() => selectedRole = value!),
                    decoration: const InputDecoration(labelText: 'Rooli'),
                  ),
                  if (selectedRole == UserRole.superAdmin)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Super Admin -rooli antaa täydet oikeudet kaikkiin yrityksiin.',
                        style: TextStyle(fontSize: 12, color: AppColors.warning),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Peruuta'),
            ),
            FilledButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (formKey.currentState!.validate()) {
                        setState(() => isLoading = true);
                        try {
                          final employeeService = EmployeeService();
                          final targetCompanyId = isSuperAdmin
                              ? selectedCompanyId!
                              : ownCompanyId ?? '';

                          final newEmployee = User(
                            id: '',
                            email: emailController.text.trim(),
                            firstName: firstNameController.text.trim(),
                            lastName: lastNameController.text.trim(),
                            phone: phoneController.text.trim(),
                            role: selectedRole,
                            companyId: targetCompanyId,
                            isActive: true,
                          );

                          await employeeService.createEmployee(
                            newEmployee,
                            creatorId: authState.user?.id ?? '',
                            creatorName: authState.user?.fullName ?? '',
                          );

                          if (context.mounted) context.pop();
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Virhe: $e')),
                            );
                          }
                        } finally {
                          if (context.mounted) setState(() => isLoading = false);
                        }
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Lisää'),
            ),
          ],
        ),
      ),
    );
  }

  void _showViewEmployeeDialog(BuildContext context, User employee) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(employee.fullName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Sähköposti', employee.email),
            const SizedBox(height: 8),
            _buildDetailRow('Puhelin', employee.phone),
            const SizedBox(height: 8),
            _buildDetailRow('Rooli', employee.role.displayName),
            const SizedBox(height: 8),
            _buildDetailRow(
              'Tila',
              employee.isActive ? 'Aktiivinen' : 'Passiivinen',
            ),
            const SizedBox(height: 8),
            _buildDetailRow(
              'Luotu',
              '${employee.createdAt.day}.${employee.createdAt.month}.${employee.createdAt.year}',
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Sulje')),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(label, style: TextStyle(color: AppColors.textSecondary)),
        ),
        Expanded(child: Text(value)),
      ],
    );
  }

  void _showEditEmployeeDialog(
    BuildContext context,
    User employee,
    WidgetRef ref,
    String companyId,
  ) {
    final firstNameController = TextEditingController(text: employee.firstName);
    final lastNameController = TextEditingController(text: employee.lastName);
    final emailController = TextEditingController(text: employee.email);
    final phoneController = TextEditingController(text: employee.phone ?? '');
    final formKey = GlobalKey<FormState>();
    UserRole selectedRole = employee.role;
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Muokkaa työntekijää'),
          content: SingleChildScrollView(
            child: Form(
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
                    validator: (value) {
                      if (value!.isEmpty) return 'Syötä sähköposti';
                      if (!value.contains('@')) return 'Syötä kelvollinen sähköposti';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: phoneController,
                    decoration: const InputDecoration(labelText: 'Puhelin'),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<UserRole>(
                    value: selectedRole,
                    items: UserRole.values.map((role) {
                      return DropdownMenuItem(
                        value: role,
                        child: Text(role.displayName),
                      );
                    }).toList(),
                    onChanged: (value) => setState(() => selectedRole = value!),
                    decoration: const InputDecoration(labelText: 'Rooli'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Peruuta'),
            ),
            FilledButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (formKey.currentState!.validate()) {
                        setState(() => isLoading = true);
                        try {
                          final authState = ref.read(authProvider);
                          final employeeService = EmployeeService();

                          await employeeService.updateEmployee(
                            employee.id,
                            {
                              'firstName': firstNameController.text.trim(),
                              'lastName': lastNameController.text.trim(),
                              'email': emailController.text.trim(),
                              'phone': phoneController.text.trim(),
                              'role': selectedRole.name,
                            },
                            updaterId: authState.user?.id ?? '',
                            updaterName: authState.user?.fullName ?? '',
                            companyId: companyId,
                          );

                          if (context.mounted) context.pop();
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Virhe: $e')),
                            );
                          }
                        } finally {
                          if (context.mounted) setState(() => isLoading = false);
                        }
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Tallenna'),
            ),
          ],
        ),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nykyinen rooli: ${employee.role.displayName}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Text(employee.role.description),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            _buildPermissionCheck('Hallitsee yrityksiä', employee.role == UserRole.superAdmin),
            _buildPermissionCheck('Hallitsee omaa yritystä', employee.role != UserRole.employee),
            _buildPermissionCheck('Näkee lomakkeet', employee.role != UserRole.superAdmin),
            _buildPermissionCheck('Näkee tehtävät', employee.role != UserRole.superAdmin),
            _buildPermissionCheck('Näkee henkilöstön', true),
          ],
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Sulje')),
        ],
      ),
    );
  }

  Widget _buildPermissionCheck(String permission, bool enabled) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            enabled ? Icons.check_circle : Icons.cancel,
            size: 16,
            color: enabled ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 8),
          Text(permission),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(
    BuildContext context,
    User employee,
    WidgetRef ref,
    String companyId,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Poista työntekijä'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber, size: 48, color: AppColors.warning),
            const SizedBox(height: 16),
            Text('Haluatko varmasti poistaa työntekijän "${employee.fullName}"?'),
            const SizedBox(height: 8),
            Text(
              'Tämä toiminto on peruuttamaton.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            style: FilledButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () async {
              try {
                final authState = ref.read(authProvider);
                final employeeService = EmployeeService();

                await employeeService.deleteEmployee(
                  employee.id,
                  deleterId: authState.user?.id ?? '',
                  deleterName: authState.user?.fullName ?? '',
                  companyId: companyId,
                );

                if (context.mounted) context.pop();
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Virhe: $e')),
                  );
                }
              }
            },
            child: const Text('Poista'),
          ),
        ],
      ),
    );
  }
}
