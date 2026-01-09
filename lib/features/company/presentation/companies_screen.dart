import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/company_service.dart';
import '../../../core/services/log_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/models/user_model.dart';

/// Yritysten hallintanäkymä.
class CompaniesScreen extends ConsumerWidget {
  const CompaniesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final canManage = authState.canManageCompanies;
    final companyService = CompanyService();
    final logService = LogService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yritykset'),
        actions: [
          if (canManage)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _showAddCompanyDialog(context, ref, logService),
              tooltip: 'Lisää yritys',
            ),
        ],
      ),
      body: FutureBuilder<List<Company>>(
        future: canManage ? companyService.getAllCompanies() : null,
        builder: (context, snapshot) {
          if (!canManage) {
            return const Center(child: Text('Sinulla ei ole oikeutta nähdä yrityksiä.'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Virhe: ${snapshot.error}'));
          }

          final companies = snapshot.data ?? [];

          if (companies.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.business, size: 64, color: AppColors.textSecondary),
                  const SizedBox(height: 16),
                  Text('Ei yrityksiä', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () => _showAddCompanyDialog(context, ref, logService),
                    icon: const Icon(Icons.add),
                    label: const Text('Lisää ensimmäinen yritys'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: companies.length,
            itemBuilder: (context, index) {
              final company = companies[index];
              return _buildCompanyCard(context, company, canManage, ref, logService);
            },
          );
        },
      ),
    );
  }

  Widget _buildCompanyCard(
    BuildContext context,
    Company company,
    bool canManage,
    WidgetRef ref,
    LogService logService,
  ) {
    final companyService = CompanyService();

    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          ListTile(
            leading: company.logoUrl != null
                ? CircleAvatar(
                    backgroundImage: NetworkImage(company.logoUrl!),
                    backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  )
                : CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                    child: Text(company.name[0], style: const TextStyle(color: AppColors.primary)),
                  ),
            title: Text(company.name),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (company.email != null) Text(company.email!),
                Text(company.isActive ? 'aktiivinen' : 'poistettu käytöstä'),
              ],
            ),
            trailing: PopupMenuButton<String>(
              itemBuilder: (context) => [
                if (canManage) ...[
                  const PopupMenuItem(value: 'edit', child: Text('Muokkaa tietoja')),
                  const PopupMenuItem(value: 'logo', child: Text('Vaihda logo')),
                  const PopupMenuItem(value: 'features', child: Text('Ominaisuudet')),
                  PopupMenuItem(
                    value: 'status',
                    child: Text(company.isActive ? 'Pysäytä' : 'Aktivoi'),
                  ),
                  const PopupMenuItem(value: 'backup', child: Text('Varmuuskopio')),
                  const PopupMenuItem(value: 'delete', child: Text('Poista')),
                ] else ...[
                  const PopupMenuItem(value: 'view', child: Text('Näytä tiedot')),
                ],
              ],
              onSelected: (value) async {
                switch (value) {
                  case 'edit':
                    _showEditCompanyDialog(context, company, ref, logService);
                    break;
                  case 'logo':
                    _showLogoPicker(context, company, ref, logService);
                    break;
                  case 'features':
                    _showFeaturesDialog(context, company, ref, logService);
                    break;
                  case 'status':
                    await companyService.updateCompany(company.id, {'is_active': !company.isActive});
                    break;
                  case 'backup':
                    _showBackupDialog(context, company, ref);
                    break;
                  case 'delete':
                    _showDeleteConfirmation(context, company, ref, logService);
                    break;
                }
              },
            ),
            onTap: () {},
          ),
          if (company.description != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                company.description!,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (company.enabledFeatures.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 4,
                children: company.enabledFeatures.map((feature) {
                  return Chip(
                    label: Text(feature.displayName, style: const TextStyle(fontSize: 10)),
                    backgroundColor: AppColors.success.withValues(alpha: 0.2),
                    labelStyle: const TextStyle(color: AppColors.success),
                    padding: EdgeInsets.zero,
                  );
                }).toList(),
              ),
            ),
          // Yhteystiedot
          if (company.phone != null || company.city != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  if (company.phone != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: Row(
                        children: [
                          const Icon(Icons.phone, size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(company.phone!, style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  if (company.city != null)
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(company.city!, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showAddCompanyDialog(BuildContext context, WidgetRef ref, LogService logService) {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final postalCodeController = TextEditingController();
    final cityController = TextEditingController();
    final descriptionController = TextEditingController();
    final businessIdController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final selectedFeatures = <CompanyFeature>{};

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Uusi yritys'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Yrityksen nimi *'),
                  validator: (value) => value!.isEmpty ? 'Syötä yrityksen nimi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: businessIdController,
                  decoration: const InputDecoration(labelText: 'Y-tunnus'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(labelText: 'Sähköposti'),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Puhelinnumero'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: 'Osoite'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: postalCodeController,
                        decoration: const InputDecoration(labelText: 'Postinumero'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: cityController,
                        decoration: const InputDecoration(labelText: 'Kaupunki'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'Kuvaus'),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                const Text('Ominaisuudet:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: CompanyFeature.values.map((feature) {
                    return FilterChip(
                      label: Text(feature.displayName),
                      selected: selectedFeatures.contains(feature),
                      onSelected: (selected) {
                        if (selected) {
                          selectedFeatures.add(feature);
                        } else {
                          selectedFeatures.remove(feature);
                        }
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final authState = ref.read(authProvider);
                final companyService = CompanyService();
                
                final newCompany = Company(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  email: emailController.text.isNotEmpty ? emailController.text : null,
                  phone: phoneController.text.isNotEmpty ? phoneController.text : null,
                  address: addressController.text.isNotEmpty ? addressController.text : null,
                  postalCode: postalCodeController.text.isNotEmpty ? postalCodeController.text : null,
                  city: cityController.text.isNotEmpty ? cityController.text : null,
                  description: descriptionController.text.isNotEmpty ? descriptionController.text : null,
                  businessId: businessIdController.text.isNotEmpty ? businessIdController.text : null,
                  isActive: true,
                  enabledFeatures: selectedFeatures,
                  createdAt: DateTime.now(),
                );
                
                await companyService.createCompany(newCompany);
                
                // Kirjaa lokiin
                await logService.log(
                  userId: authState.user?.id ?? 'unknown',
                  userName: authState.user?.fullName ?? 'Tuntematon',
                  companyId: newCompany.id,
                  action: LogAction.create,
                  entityType: 'company',
                  entityId: newCompany.id,
                  details: 'Uusi yritys: ${newCompany.name}',
                );
                
                if (context.mounted) context.pop();
              }
            },
            child: const Text('Lisää'),
          ),
        ],
      ),
    );
  }

  void _showEditCompanyDialog(
    BuildContext context,
    Company company,
    WidgetRef ref,
    LogService logService,
  ) {
    final nameController = TextEditingController(text: company.name);
    final emailController = TextEditingController(text: company.email ?? '');
    final phoneController = TextEditingController(text: company.phone ?? '');
    final addressController = TextEditingController(text: company.address ?? '');
    final postalCodeController = TextEditingController(text: company.postalCode ?? '');
    final cityController = TextEditingController(text: company.city ?? '');
    final descriptionController = TextEditingController(text: company.description ?? '');
    final businessIdController = TextEditingController(text: company.businessId ?? '');
    final formKey = GlobalKey<FormState>();
    final selectedFeatures = <CompanyFeature>{}..addAll(company.enabledFeatures);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Muokkaa yritystä'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Yrityksen nimi *'),
                  validator: (value) => value!.isEmpty ? 'Syötä yrityksen nimi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: businessIdController,
                  decoration: const InputDecoration(labelText: 'Y-tunnus'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: emailController,
                  decoration: const InputDecoration(labelText: 'Sähköposti'),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Puhelinnumero'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: 'Osoite'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: postalCodeController,
                        decoration: const InputDecoration(labelText: 'Postinumero'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: cityController,
                        decoration: const InputDecoration(labelText: 'Kaupunki'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'Kuvaus'),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                const Text('Ominaisuudet:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: CompanyFeature.values.map((feature) {
                    return FilterChip(
                      label: Text(feature.displayName),
                      selected: selectedFeatures.contains(feature),
                      onSelected: (selected) {
                        if (selected) {
                          selectedFeatures.add(feature);
                        } else {
                          selectedFeatures.remove(feature);
                        }
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final authState = ref.read(authProvider);
                final companyService = CompanyService();
                
                final updatedCompany = company.copyWith(
                  name: nameController.text,
                  email: emailController.text.isNotEmpty ? emailController.text : null,
                  phone: phoneController.text.isNotEmpty ? phoneController.text : null,
                  address: addressController.text.isNotEmpty ? addressController.text : null,
                  postalCode: postalCodeController.text.isNotEmpty ? postalCodeController.text : null,
                  city: cityController.text.isNotEmpty ? cityController.text : null,
                  description: descriptionController.text.isNotEmpty ? descriptionController.text : null,
                  businessId: businessIdController.text.isNotEmpty ? businessIdController.text : null,
                  enabledFeatures: selectedFeatures,
                );
                
                await companyService.updateCompanyFull(company.id, updatedCompany);
                
                // Kirjaa lokiin
                await logService.log(
                  userId: authState.user?.id ?? 'unknown',
                  userName: authState.user?.fullName ?? 'Tuntematon',
                  companyId: company.id,
                  action: LogAction.update,
                  entityType: 'company',
                  entityId: company.id,
                  details: 'Päivitetty yritys: ${updatedCompany.name}',
                );
                
                if (context.mounted) context.pop();
              }
            },
            child: const Text('Tallenna'),
          ),
        ],
      ),
    );
  }

  void _showLogoPicker(
    BuildContext context,
    Company company,
    WidgetRef ref,
    LogService logService,
  ) async {
    final picker = ImagePicker();
    final authState = ref.read(authProvider);
    
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    
    if (pickedFile != null) {
      final file = File(pickedFile.path);
      final bytes = await file.readAsBytes();
      final companyService = CompanyService();
      
      final logoUrl = await companyService.updateLogo(
        company.id,
        bytes,
        pickedFile.name,
      );
      
      if (logoUrl != null) {
        // Kirjaa lokiin
        await logService.log(
          userId: authState.user?.id ?? 'unknown',
          userName: authState.user?.fullName ?? 'Tuntematon',
          companyId: company.id,
          action: LogAction.upload,
          entityType: 'company_logo',
          entityId: company.id,
          details: 'Logo päivitetty',
        );
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Logo päivitetty')),
          );
        }
      }
    }
  }

  void _showFeaturesDialog(
    BuildContext context,
    Company company,
    WidgetRef ref,
    LogService logService,
  ) {
    final selectedFeatures = <CompanyFeature>{}..addAll(company.enabledFeatures);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Ominaisuudet: ${company.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              children: CompanyFeature.values.map((feature) {
                return FilterChip(
                  label: Text(feature.displayName),
                  selected: selectedFeatures.contains(feature),
                  onSelected: (selected) {
                    if (selected) {
                      selectedFeatures.add(feature);
                    } else {
                      selectedFeatures.remove(feature);
                    }
                  },
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            onPressed: () async {
              final authState = ref.read(authProvider);
              final companyService = CompanyService();
              
              await companyService.updateCompany(company.id, {
                'enabled_features': selectedFeatures.map((e) => e.name).toList(),
              });
              
              // Kirjaa lokiin
              await logService.log(
                userId: authState.user?.id ?? 'unknown',
                userName: authState.user?.fullName ?? 'Tuntematon',
                companyId: company.id,
                action: LogAction.update,
                entityType: 'company_features',
                entityId: company.id,
                details: 'Ominaisuudet päivitetty',
              );
              
              if (context.mounted) context.pop();
            },
            child: const Text('Tallenna'),
          ),
        ],
      ),
    );
  }

  void _showBackupDialog(BuildContext context, Company company, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Varmuuskopio: ${company.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.backup, size: 48, color: AppColors.primary),
            const SizedBox(height: 16),
            const Text('Luo varmuuskopio yrityksen tiedoista.'),
            const SizedBox(height: 8),
            const Text(
              'Varmuuskopio sisältää kaikki työntekijät, tehtävät ja lomakkeet (anonymisoituna).',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton.icon(
            onPressed: () async {
              final authState = ref.read(authProvider);
              // Toteuta backup
              if (context.mounted) context.pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Varmuuskopiointi käynnissä...')),
              );
            },
            icon: const Icon(Icons.save),
            label: const Text('Luo varmuuskopio'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(
    BuildContext context,
    Company company,
    WidgetRef ref,
    LogService logService,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Poista yritys'),
        content: Text('Haluatko varmasti poistaa yrityksen "${company.name}"?'),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Peruuta')),
          FilledButton(
            style: FilledButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () async {
              final authState = ref.read(authProvider);
              final companyService = CompanyService();
              
              await companyService.deleteCompany(company.id);
              
              // Kirjaa lokiin
              await logService.log(
                userId: authState.user?.id ?? 'unknown',
                userName: authState.user?.fullName ?? 'Tuntematon',
                companyId: company.id,
                action: LogAction.delete,
                entityType: 'company',
                entityId: company.id,
                details: 'Poistettu yritys: ${company.name}',
              );
              
              if (context.mounted) context.pop();
            },
            child: const Text('Poista'),
          ),
        ],
      ),
    );
  }
}
