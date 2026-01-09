import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';

/// Asetusnäkymä.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Asetukset')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSection(
            context,
            title: 'Käyttäjä',
            items: [
              _buildSettingItem(context, Icons.person, 'Profiili', 'Hallinnoi käyttäjätietoja'),
              _buildSettingItem(context, Icons.vpn_key, 'Salasana', 'Vaihda salasana'),
            ],
          ),
          const SizedBox(height: 24),
          _buildSection(
            context,
            title: 'Yritys',
            items: [
              _buildSettingItem(context, Icons.business, 'Yritystiedot', 'Hallinnoi yrityksen tietoja'),
              _buildSettingItem(context, Icons.group_add, 'Käyttöoikeudet', 'Hallinnoi käyttöoikeusryhmiä'),
            ],
          ),
          const SizedBox(height: 24),
          _buildSection(
            context,
            title: 'Synkronointi',
            items: [
              _buildSettingItem(context, Icons.sync, 'Synkronoi nyt', 'Lataa uusin data pilvestä'),
              _buildSettingItem(context, Icons.cloud_off, 'Offline-tila', 'Hallinnoi offline-asetuksia'),
            ],
          ),
          const SizedBox(height: 24),
          _buildSection(
            context,
            title: 'Tietoja',
            items: [
              _buildSettingItem(context, Icons.info, 'Tietoa sovelluksesta', 'BC Smart Things v1.0.0'),
              _buildSettingItem(context, Icons.description, 'Käyttöehdot', 'Lue käyttöehdot'),
              _buildSettingItem(context, Icons.privacy_tip, 'Tietosuojakäytäntö', 'Lue tietosuojakäytäntö'),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.go('/login'),
              icon: const Icon(Icons.logout),
              label: const Text('Kirjaudu ulos'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(BuildContext context, {required String title, required List<Widget> items}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 8),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.primary)),
        ),
        Card(
          color: AppColors.surface,
          child: Column(children: items),
        ),
      ],
    );
  }

  Widget _buildSettingItem(BuildContext context, IconData icon, String title, String subtitle) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title),
      subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textSecondary)),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
      onTap: () {},
    );
  }
}
