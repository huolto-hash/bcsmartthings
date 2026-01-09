import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/form_service.dart';
import '../../../core/models/user_model.dart';

/// Valittu välilehti.
final selectedTabProvider = StateProvider<int>((ref) => 0);

/// Lomakkeiden hallintanäkymä.
class FormsScreen extends ConsumerWidget {
  const FormsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final canUseForms = authState.canUseForms;
    final userRole = authState.user?.role;
    final selectedTab = ref.watch(selectedTabProvider);
    final formService = FormService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lomakkeet'),
        actions: [
          if (!canUseForms && userRole != UserRole.superAdmin)
            IconButton(
              icon: const Icon(Icons.lock),
              tooltip: 'Ei käyttöoikeutta',
              onPressed: () {},
            ),
        ],
      ),
      body: Column(
        children: [
          if (!canUseForms && userRole != UserRole.superAdmin)
            Container(
              padding: const EdgeInsets.all(16),
              color: AppColors.warning.withValues(alpha: 0.1),
              child: Row(
                children: [
                  const Icon(Icons.warning, color: AppColors.warning),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Yritykselläsi ei ole käyttöoikeutta lomakkeisiin. Ota yhteyttä ylläpitäjään.',
                      style: TextStyle(color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          if (userRole == UserRole.superAdmin)
            Container(
              padding: const EdgeInsets.all(16),
              color: AppColors.info.withValues(alpha: 0.1),
              child: Row(
                children: [
                  const Icon(Icons.info, color: AppColors.info),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Et näe muiden yritysten lomakkeita tietosuojasyistä.',
                      style: TextStyle(color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          TabBar(
            tabs: const [
              Tab(text: 'Lomakemallit'),
              Tab(text: 'Täytetyt lomakkeet'),
            ],
            onTap: (index) => ref.read(selectedTabProvider.notifier).state = index,
          ),
          Expanded(
            child: selectedTab == 0
                ? _buildTemplatesList(context, formService, canUseForms, userRole)
                : _buildEntriesList(context, authState),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplatesList(BuildContext context, FormService formService, bool canUseForms, UserRole? userRole) {
    final canCreate = userRole == UserRole.superAdmin || userRole == UserRole.companyAdmin;

    return FutureBuilder<List<FormTemplate>>(
      future: formService.getAllTemplates(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Virhe: ${snapshot.error}'));
        }

        final templates = snapshot.data ?? [];

        if (templates.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.description, size: 64, color: AppColors.textSecondary),
                const SizedBox(height: 16),
                Text('Ei lomakemalleja', style: Theme.of(context).textTheme.titleMedium),
                if (canCreate) ...[
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () => _showCreateTemplateDialog(context, formService),
                    icon: const Icon(Icons.add),
                    label: const Text('Luo lomakemalli'),
                  ),
                ],
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: templates.length,
          itemBuilder: (context, index) {
            final template = templates[index];
            return _buildTemplateCard(context, template, canUseForms, canCreate, formService);
          },
        );
      },
    );
  }

  Widget _buildTemplateCard(BuildContext context, FormTemplate template, bool canUseForms, bool canCreate, FormService formService) {
    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.description, color: AppColors.primary),
        title: Text(template.title),
        subtitle: Text('${template.type}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canCreate)
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _showEditTemplateDialog(context, template, formService),
                tooltip: 'Muokkaa',
              ),
            if (canCreate)
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => _showDeleteTemplateConfirmation(context, template, formService),
                tooltip: 'Poista',
              ),
            FilledButton.tonal(
              onPressed: canUseForms ? () => context.go('/forms/fill/${template.id}') : null,
              child: const Text('Täytä'),
            ),
          ],
        ),
        onTap: () {},
      ),
    );
  }

  Widget _buildEntriesList(BuildContext context, AuthState authState) {
    // Täytetyt lomakkeet - näytetään viestit että tämä toiminto on tulossa
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.assignment_turned_in, size: 64, color: AppColors.textSecondary),
          const SizedBox(height: 16),
          Text('Täytetyt lomakkeet', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Tämä toiminto on tulossa pian.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  void _showCreateTemplateDialog(BuildContext context, FormService formService) {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final typeController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Uusi lomakemalli'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Lomakkeen nimi'),
                validator: (value) => value!.isEmpty ? 'Syötä nimi' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Kuvaus'),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: typeController,
                decoration: const InputDecoration(labelText: 'Tyyppi (esim. Huolto, Tarkastus)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final newTemplate = FormTemplate(
                  id: '',
                  title: titleController.text,
                  description: descriptionController.text,
                  type: typeController.text,
                  createdBy: '',
                  createdAt: DateTime.now(),
                );
                await formService.createTemplate(newTemplate);
                if (context.mounted) context.pop();
              }
            },
            child: const Text('Luo'),
          ),
        ],
      ),
    );
  }

  void _showEditTemplateDialog(BuildContext context, FormTemplate template, FormService formService) {
    final titleController = TextEditingController(text: template.title);
    final descriptionController = TextEditingController(text: template.description);
    final typeController = TextEditingController(text: template.type);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Muokkaa lomakemallia'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Lomakkeen nimi'),
                validator: (value) => value!.isEmpty ? 'Syötä nimi' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Kuvaus'),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: typeController,
                decoration: const InputDecoration(labelText: 'Tyyppi'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                await formService.updateTemplate(template.id, {
                  'title': titleController.text,
                  'description': descriptionController.text,
                  'type': typeController.text,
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

  void _showDeleteTemplateConfirmation(BuildContext context, FormTemplate template, FormService formService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Poista lomakemalli'),
        content: Text('Haluatko varmasti poistaa lomakemallin "${template.title}"?'),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            style: FilledButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () async {
              await formService.deleteTemplate(template.id);
              if (context.mounted) context.pop();
            },
            child: const Text('Poista'),
          ),
        ],
      ),
    );
  }
}
