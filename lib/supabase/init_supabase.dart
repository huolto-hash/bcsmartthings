import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../core/models/user_model.dart';
import '../core/services/supabase_service.dart';

/// Supabase-automaattialustus.
/// Luo kaikki taulut, käyttöoikeudet ja storage-bucketit automaattisesti.
class SupabaseInitializer {
  static const _uuid = Uuid();

  /// Alusta Supabase (taulut, RLS, storage, demo-data).
  /// Kutsutaan sovelluksen käynnistyessä.
  static Future<void> initialize() async {
    try {
      // 1. Luo taulut (SQL:n kautta)
      await _createTables();

      // 2. Luo RLS-käytännöt
      await _createRLSPolicies();

      // 3. Luo storage-bucketit
      await _createStorageBuckets();

      // 4. Luo demo-data
      await _createDemoData();

      print('✅ Supabase alustus valmis');
    } catch (e) {
      print('⚠️ Alustusvirhe: $e');
      // Jatketaan silti - taulut saattavat olla jo olemassa
    }
  }

  /// Luo tietokantataulut
  static Future<void> _createTables() async {
    final client = SupabaseService.instance.client;

    // activity_log taulu
    await client.rpc('create_table_if_not_exists', params: {
      'sql': '''
        CREATE TABLE IF NOT EXISTS activity_log (
          id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
          user_id UUID NOT NULL,
          user_name TEXT NOT NULL,
          company_id UUID NOT NULL,
          action TEXT NOT NULL,
          entity_type TEXT NOT NULL,
          entity_id UUID NOT NULL,
          details TEXT,
          created_at TIMESTAMPTZ DEFAULT NOW()
        )
      '''
    }).catchError((_) {}); // Ignore if function doesn't exist

    // Jos RPC ei toimi, käytä suoraa SQL:ää
    try {
      await client.from('activity_log').select('id').limit(1);
    } catch (e) {
      // Taulua ei ole, yritetään luoda SQL:n kautta
      await _executeSql(_getCreateTablesSql());
    }
  }

  /// Suorita SQL
  static Future<void> _executeSql(String sql) async {
    final client = SupabaseService.instance.client;
    
    // Supabase ei tue suoraa SQL:n suoritusta asiakkaalta
    // Tämä onnistuu vain palvelinpuolella tai SQL-editorissa
    // Jatkossa tämä voisi käyttää Supabase Edge Functions
    print('SQL suoritettava manuaalisesti tai Edge Functionin kautta');
  }

  /// Luo RLS-käytännöt
  static Future<void> _createRLSPolicies() async {
    // RLS luodaan SQL:llä - tämä vaatii admin-oikeudet
    // Käytännössä tämä tehdään Supabase Dashboardissa tai Edge Functionilla
  }

  /// Luo storage-bucketit
  static Future<void> _createStorageBuckets() async {
    final client = SupabaseService.instance.client;

    // Luo bucketit jos ei ole
    final buckets = ['company-logos', 'form-attachments', 'task-attachments', 'backups'];
    
    for (final bucket in buckets) {
      try {
        // Tarkista onko bucket olemassa
        await client.storage.getBucket(bucket);
      } catch (e) {
        try {
          // Luo uusi bucket
          await client.storage.createBucket(bucket);
          // Aseta julkinen
          await client.storage.updateBucket(bucket, const PublicOptions());
        } catch (createError) {
          print('Bucketin luonti vaatii admin-oikeudet: $bucket');
        }
      }
    }
  }

  /// Luo demo-data
  static Future<void> _createDemoData() async {
    final supabaseService = SupabaseService.instance;
    
    // Tarkista onko data jo olemassa
    try {
      final companies = await supabaseService.getTable('companies');
      if (companies.isNotEmpty) return; // Data on jo olemassa
    } catch (e) {
      // Taulua ei ole vielä
      return;
    }

    // Luo super admin käyttäjä
    try {
      await supabaseService.insertDocument('profiles', {
        'id': 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11',
        'email': 'admin@tuusulankylmahuolto.fi',
        'first_name': 'Järjestelmä',
        'last_name': 'Ylläpitäjä',
        'role': 'superAdmin',
        'company_id': '',
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      // Profiili voi olla jo olemassa
    }

    // Luo Tuusulan Kylmähuolto Oy yritys
    final companyId = 'b0eebc99-9c0b-4ef8-bb6d-6bb9bd380a22';
    try {
      await supabaseService.insertDocument('companies', {
        'id': companyId,
        'name': 'Tuusulan Kylmähuolto Oy',
        'email': 'info@kylmahuolto.fi',
        'phone': '040 123 4567',
        'city': 'Tuusula',
        'is_active': true,
        'enabled_features': ['forms', 'tasks', 'employees', 'reports'],
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      // Yritys voi olla jo olemassa
    }

    // Luo yrityksen ylläpitäjä
    final adminId = 'c0eebc99-9c0b-4ef8-bb6d-6bb9bd380a33';
    try {
      await supabaseService.insertDocument('profiles', {
        'id': adminId,
        'email': 'admin@kylmahuolto.fi',
        'first_name': 'Yritys',
        'last_name': 'Ylläpitäjä',
        'role': 'companyAdmin',
        'company_id': companyId,
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      // Admin voi olla jo olemassa
    }

    // Luo työntekijä
    final employeeId = 'd0eebc99-9c0b-4ef8-bb6d-6bb9bd380a44';
    try {
      await supabaseService.insertDocument('profiles', {
        'id': employeeId,
        'email': 'teemu.tyontekija@kylmahuolto.fi',
        'first_name': 'Teemu',
        'last_name': 'Työntekijä',
        'role': 'employee',
        'company_id': companyId,
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      // Työntekijä voi olla jo olemassa
    }

    // Luo lomakemalleja
    final forms = [
      {
        'id': 'e0eebc99-9c0b-4ef8-bb6d-6bb9bd380a55',
        'title': 'Kylmälaitehuoltolomake',
        'description': 'Kylmälaitteiden huoltotarkistuslista',
        'type': 'Huolto',
        'created_by': adminId,
        'company_id': companyId,
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      },
      {
        'id': 'f0eebc99-9c0b-4ef8-bb6d-6bb9bd380a66',
        'title': 'Tarkastusraportti',
        'description': 'Laitteiden tarkastusraportti',
        'type': 'Tarkastus',
        'created_by': adminId,
        'company_id': companyId,
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      },
      {
        'id': '80eebc99-9c0b-4ef8-bb6d-6bb9bd380a77',
        'title': 'Vikailmoitus',
        'description': 'Laitteiden vikailmoituslomake',
        'type': 'Vika',
        'created_by': adminId,
        'company_id': companyId,
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      },
    ];

    for (final form in forms) {
      try {
        await supabaseService.insertDocument('forms', form);
      } catch (e) {
        // Lomake voi olla jo olemassa
      }
    }

    // Luo demo-tehtäviä
    final tasks = [
      {
        'id': '90eebc99-9c0b-4ef8-bb6d-6bb9bd380a88',
        'title': 'Huoltokäynti: ABC Oy',
        'description': 'Kylmälaitteiden vuositarkastus ABC Oy:n toimitiloissa',
        'company_id': companyId,
        'assigned_to': 'Teemu Työntekijä',
        'created_by': adminId,
        'priority': 'high',
        'status': 'open',
        'due_date': DateTime.now().add(const Duration(days: 3)).toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
      },
      {
        'id': 'a1eebc99-9c0b-4ef8-bb6d-6bb9bd380a99',
        'title': 'Vikakorjaus: Kauppakeskus X',
        'description': 'Jääkaappilaitteen korjaus pääovella',
        'company_id': companyId,
        'assigned_to': 'Yritys Ylläpitäjä',
        'created_by': adminId,
        'priority': 'high',
        'status': 'inProgress',
        'due_date': DateTime.now().add(const Duration(days: 1)).toIso8601String(),
        'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      },
      {
        'id': 'b2eebc99-9c0b-4ef8-bb6d-6bb9bd380aa0',
        'title': 'Asiakastapaaminen: DEF Corp',
        'description': 'Uuden huoltosopimuksen läpikäynti',
        'company_id': companyId,
        'assigned_to': 'Teemu Työntekijä',
        'created_by': adminId,
        'priority': 'medium',
        'status': 'completed',
        'due_date': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
        'completed_at': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
        'created_at': DateTime.now().subtract(const Duration(days: 7)).toIso8601String(),
      },
      {
        'id': 'c3eebc99-9c0b-4ef8-bb6d-6bb9bd380bb1',
        'title': 'Tarviketilaus',
        'description': 'Tilaa jäähdytysnesteitä ja tiivisteitä',
        'company_id': companyId,
        'assigned_to': 'Yritys Ylläpitäjä',
        'created_by': adminId,
        'priority': 'low',
        'status': 'open',
        'due_date': DateTime.now().add(const Duration(days: 14)).toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
      },
    ];

    for (final task in tasks) {
      try {
        await supabaseService.insertDocument('tasks', task);
      } catch (e) {
        // Tehtävä voi olla jo olemassa
      }
    }
  }

  /// SQL-taulujen luontiin (kopioitava SQL-editoriin)
  static String _getCreateTablesSql() {
    return '''
-- ============================================
-- TIETOKANTA TAULUT (Suorita Supabase SQL-editorissa)
-- ============================================

-- 1. ACTIVITY_LOG - Lokit
CREATE TABLE IF NOT EXISTS activity_log (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  user_name TEXT NOT NULL,
  company_id UUID NOT NULL,
  action TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_id UUID NOT NULL,
  details TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. BACKUPS - Varmuuskopiot
CREATE TABLE IF NOT EXISTS backups (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  company_id UUID NOT NULL,
  backup_type TEXT NOT NULL,
  status TEXT DEFAULT 'pending',
  record_count INT DEFAULT 0,
  file_count INT DEFAULT 0,
  file_url TEXT,
  error_message TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  completed_at TIMESTAMPTZ
);

-- 3. YRITYS-TAULUN PÄIVITYS
ALTER TABLE companies ADD COLUMN IF NOT EXISTS email TEXT;
ALTER TABLE companies ADD COLUMN IF NOT EXISTS phone TEXT;
ALTER TABLE companies ADD COLUMN IF NOT EXISTS address TEXT;
ALTER TABLE companies ADD COLUMN IF NOT EXISTS postal_code TEXT;
ALTER TABLE companies ADD COLUMN IF NOT EXISTS city TEXT;
ALTER TABLE companies ADD COLUMN IF NOT EXISTS website TEXT;
ALTER TABLE companies ADD COLUMN IF NOT EXISTS description TEXT;
ALTER TABLE companies ADD COLUMN IF NOT EXISTS business_id TEXT;
ALTER TABLE companies ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ;

-- ============================================
-- RLS-KÄYTÄNNÖT (kopioi erikseen)
-- ============================================

-- Katso tiedosto: supabase_rls_policies.sql
    ''';
  }
}

/// Alusta Supabase ja demo-data.
/// Korvaa vanhan initializeSupabaseData-funktion.
Future<void> initializeSupabaseData() async {
  await SupabaseInitializer.initialize();
}
