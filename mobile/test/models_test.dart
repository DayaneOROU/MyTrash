import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/models/admin_stats.dart';
import 'package:mobile/models/admin_user.dart';
import 'package:mobile/models/auth_response.dart';
import 'package:mobile/models/change_request_status.dart';
import 'package:mobile/models/collect_result.dart';
import 'package:mobile/models/collector_location_response.dart';
import 'package:mobile/models/collector_ref.dart';
import 'package:mobile/models/current_sector.dart';
import 'package:mobile/models/daily_report_point.dart';
import 'package:mobile/models/device_platform.dart';
import 'package:mobile/models/device_token.dart';
import 'package:mobile/models/geo_position.dart';
import 'package:mobile/models/household.dart';
import 'package:mobile/models/household_contact.dart';
import 'package:mobile/models/household_location_response.dart';
import 'package:mobile/models/household_summary.dart';
import 'package:mobile/models/json_utils.dart';
import 'package:mobile/models/map_marker.dart';
import 'package:mobile/models/map_marker_color.dart';
import 'package:mobile/models/page_meta.dart';
import 'package:mobile/models/register_response.dart';
import 'package:mobile/models/report.dart';
import 'package:mobile/models/report_admin_view.dart';
import 'package:mobile/models/report_collector_view.dart';
import 'package:mobile/models/report_status.dart';
import 'package:mobile/models/route_response.dart';
import 'package:mobile/models/route_start.dart';
import 'package:mobile/models/route_step.dart';
import 'package:mobile/models/sector.dart';
import 'package:mobile/models/sector_boundary.dart';
import 'package:mobile/models/sector_change_request.dart';
import 'package:mobile/models/sector_ref.dart';
import 'package:mobile/models/temporary_password_response.dart';
import 'package:mobile/models/user.dart';
import 'package:mobile/models/user_role.dart';
import 'package:mobile/models/validation_error.dart';

Map<String, dynamic> _json(String source) => jsonDecode(source) as Map<String, dynamic>;

const String _sectorRefJson = r'''
{ "id": 1, "name": "Secteur Centre", "code": "CTR-01" }
''';

const String _userJson = r'''
{
    "id": 3,
    "name": "Éboueur Centre 1",
    "email": "eboueur1@example.test",
    "phone": null,
    "role": "collector",
    "sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
    "latitude": null,
    "longitude": null,
    "address_note": null,
    "is_active": true,
    "must_change_password": false,
    "last_login_at": "2026-12-17T21:56:54+01:00"
}
''';

const String _reportJson = r'''
{
    "id": 1,
    "status": "pending",
    "latitude": 6.3703,
    "longitude": 2.3912,
    "sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
    "reported_at": "2026-12-17T21:57:09+01:00",
    "collected_at": null,
    "collector": null
}
''';

void main() {
  group('SectorRef', () {
    test('fromJson lit id, name et code', () {
      final sector = SectorRef.fromJson(_json(_sectorRefJson));
      expect(sector.id, 1);
      expect(sector.name, 'Secteur Centre');
      expect(sector.code, 'CTR-01');
    });
  });

  group('User', () {
    test('fromJson lit le profil complet et parse la date', () {
      final user = User.fromJson(_json(_userJson));
      expect(user.id, 3);
      expect(user.name, 'Éboueur Centre 1');
      expect(user.email, 'eboueur1@example.test');
      expect(user.phone, isNull);
      expect(user.role, UserRole.collector);
      expect(user.sector?.code, 'CTR-01');
      expect(user.latitude, isNull);
      expect(user.longitude, isNull);
      expect(user.addressNote, isNull);
      expect(user.isActive, isTrue);
      expect(user.mustChangePassword, isFalse);
      expect(user.lastLoginAt, DateTime.parse('2026-12-17T21:56:54+01:00'));
      expect(user.isAdmin, isFalse);
    });

    test('fromJson accepte un super_admin sans secteur', () {
      final user = User.fromJson(_json(r'''
{
    "id": 1,
    "name": "Super Admin",
    "email": "superadmin@example.test",
    "phone": null,
    "role": "super_admin",
    "sector": null,
    "latitude": null,
    "longitude": null,
    "address_note": null,
    "is_active": true,
    "must_change_password": false,
    "last_login_at": null
}
'''));
      expect(user.role, UserRole.superAdmin);
      expect(user.sector, isNull);
      expect(user.isAdmin, isTrue);
      expect(user.lastLoginAt, isNull);
    });
  });

  group('AuthResponse', () {
    test('fromJson lit token, token_type, user et must_change_password', () {
      final auth = AuthResponse.fromJson(_json(r'''
{
    "token": "5|YHLCKgMmYe97cwJ6VmNlWJ5fErXyaK44q1bTm5Dq7eda1912",
    "token_type": "Bearer",
    "user": {
        "id": 3,
        "name": "Éboueur Centre 1",
        "email": "eboueur1@example.test",
        "phone": null,
        "role": "collector",
        "sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
        "latitude": null,
        "longitude": null,
        "address_note": null,
        "is_active": true,
        "must_change_password": false,
        "last_login_at": "2026-12-17T21:56:54+01:00"
    },
    "must_change_password": false
}
'''));
      expect(auth.token, startsWith('5|'));
      expect(auth.tokenType, 'Bearer');
      expect(auth.user.id, 3);
      expect(auth.user.role, UserRole.collector);
      expect(auth.mustChangePassword, isFalse);
    });
  });

  group('RegisterResponse', () {
    test('fromJson fonctionne sans must_change_password à la racine', () {
      final register = RegisterResponse.fromJson(_json(r'''
{
    "token": "7|yMVPSVDBsL2fWj1yGe0ZQ2dTNEY4LcAwab7Mgfy9e3a35fca",
    "token_type": "Bearer",
    "user": {
        "id": 5,
        "name": "Ménage Inscription",
        "email": "menage2@example.test",
        "phone": "+237600000002",
        "role": "household",
        "sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
        "latitude": 6.3712,
        "longitude": 2.3915,
        "address_note": "Près du marché",
        "is_active": true,
        "must_change_password": false,
        "last_login_at": null
    }
}
'''));
      expect(register.tokenType, 'Bearer');
      expect(register.user.role, UserRole.household);
      expect(register.user.latitude, 6.3712);
      expect(register.user.longitude, 2.3915);
      expect(register.user.addressNote, 'Près du marché');
    });
  });

  group('Report (vue ménage)', () {
    test('fromJson lit un signalement en attente', () {
      final report = Report.fromJson(_json(_reportJson));
      expect(report.id, 1);
      expect(report.status, ReportStatus.pending);
      expect(report.latitude, 6.3703);
      expect(report.longitude, 2.3912);
      expect(report.sector?.name, 'Secteur Centre');
      expect(report.reportedAt, DateTime.parse('2026-12-17T21:57:09+01:00'));
      expect(report.collectedAt, isNull);
      expect(report.collector, isNull);
      expect(report.isCancellable, isTrue);
    });

    test('fromJson lit un signalement ramassé (collector renseigné)', () {
      final report = Report.fromJson(_json(r'''
{
    "id": 2,
    "status": "collected",
    "latitude": 6.3703,
    "longitude": 2.3912,
    "sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
    "reported_at": "2026-12-17T21:57:09+01:00",
    "collected_at": "2026-12-17T21:57:31+01:00",
    "collector": { "id": 3, "name": "Éboueur Centre 1" }
}
'''));
      expect(report.status, ReportStatus.collected);
      expect(report.collector?.id, 3);
      expect(report.collectedAt, isNotNull);
      expect(report.isCancellable, isFalse);
    });
  });

  group('CollectorRef', () {
    test('fromJson lit id et name', () {
      final collector = CollectorRef.fromJson(_json(r'{ "id": 3, "name": "Éboueur Centre 1" }'));
      expect(collector.id, 3);
      expect(collector.name, 'Éboueur Centre 1');
    });
  });

  group('HouseholdContact', () {
    test('fromJson lit name et phone', () {
      final contact = HouseholdContact.fromJson(_json(r'''
{ "name": "Ménage Inscription", "phone": "+237600000002" }
'''));
      expect(contact.name, 'Ménage Inscription');
      expect(contact.phone, '+237600000002');
    });
  });

  group('HouseholdSummary', () {
    test('fromJson lit id, name, email et phone', () {
      final summary = HouseholdSummary.fromJson(_json(r'''
{ "id": 4, "name": "Ménage Test 1", "email": "menage1@example.test", "phone": null }
'''));
      expect(summary.id, 4);
      expect(summary.email, 'menage1@example.test');
      expect(summary.phone, isNull);
    });
  });

  group('ReportCollectorView', () {
    test('fromJson lit distance_m et created_at', () {
      final view = ReportCollectorView.fromJson(_json(r'''
{
    "id": 2,
    "household": { "name": "Ménage Inscription", "phone": "+237600000002" },
    "latitude": 6.3712,
    "longitude": 2.3915,
    "distance_m": 105,
    "created_at": "2026-12-17T21:57:23+01:00"
}
'''));
      expect(view.id, 2);
      expect(view.household?.name, 'Ménage Inscription');
      expect(view.distanceM, 105);
      expect(view.hasDistance, isTrue);
      expect(view.createdAt, DateTime.parse('2026-12-17T21:57:23+01:00'));
    });

    test('fromJson accepte distance_m null (requête sans position)', () {
      final view = ReportCollectorView.fromJson(_json(r'''
{
    "id": 1,
    "household": { "name": "Ménage Test 1", "phone": null },
    "latitude": 6.3703,
    "longitude": 2.3912,
    "distance_m": null,
    "created_at": "2026-12-17T21:57:09+01:00"
}
'''));
      expect(view.distanceM, isNull);
      expect(view.hasDistance, isFalse);
      expect(view.household?.phone, isNull);
    });
  });

  group('ReportAdminView', () {
    test('fromJson lit household, sector et collector', () {
      final view = ReportAdminView.fromJson(_json(r'''
{
    "id": 1,
    "status": "collected",
    "latitude": 6.3703,
    "longitude": 2.3912,
    "reported_at": "2026-12-17T21:57:09+01:00",
    "collected_at": "2026-12-17T21:57:31+01:00",
    "household": {
        "id": 4,
        "name": "Ménage Test 1",
        "email": "menage1@example.test",
        "phone": null
    },
    "sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
    "collector": { "id": 3, "name": "Éboueur Centre 1" }
}
'''));
      expect(view.id, 1);
      expect(view.status, ReportStatus.collected);
      expect(view.isPending, isFalse);
      expect(view.household?.id, 4);
      expect(view.household?.email, 'menage1@example.test');
      expect(view.sector?.code, 'CTR-01');
      expect(view.collector?.name, 'Éboueur Centre 1');
    });
  });

  group('Household', () {
    test('fromJson lit un élément de liste (sans reports_count)', () {
      final household = Household.fromJson(_json(r'''
{
    "id": 5,
    "name": "Ménage Inscription",
    "email": "menage2@example.test",
    "phone": "+237600000002",
    "address_note": "Près du marché",
    "latitude": 6.3712,
    "longitude": 2.3915,
    "is_active": true,
    "sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
    "pending_reports_count": 1,
    "created_at": "2026-12-17T21:57:01+01:00"
}
'''));
      expect(household.id, 5);
      expect(household.pendingReportsCount, 1);
      expect(household.hasLocation, isTrue);
      expect(household.reportsCount, isNull);
      expect(household.lastLoginAt, isNull);
    });

    test('fromJson lit la vue détaillée (reports_count présent)', () {
      final household = Household.fromJson(_json(r'''
{
    "id": 4,
    "name": "Ménage Test 1",
    "email": "menage1@example.test",
    "phone": null,
    "address_note": null,
    "latitude": 6.385,
    "longitude": 2.395,
    "is_active": true,
    "sector": { "id": 2, "name": "Secteur Nord", "code": "NRD-01" },
    "pending_reports_count": 0,
    "created_at": "2026-12-17T21:56:23+01:00",
    "reports_count": 2,
    "last_login_at": "2026-12-17T21:56:34+01:00"
}
'''));
      expect(household.reportsCount, 2);
      expect(household.lastLoginAt, DateTime.parse('2026-12-17T21:56:34+01:00'));
      expect(household.sector?.code, 'NRD-01');
    });
  });

  group('AdminUser', () {
    test('fromJson lit created_by (nom) et created_at', () {
      final user = AdminUser.fromJson(_json(r'''
{
    "id": 3,
    "name": "Éboueur Centre 1",
    "email": "eboueur1@example.test",
    "phone": null,
    "role": "collector",
    "sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
    "is_active": true,
    "must_change_password": false,
    "created_by": null,
    "last_login_at": "2026-12-17T21:56:54+01:00",
    "created_at": "2026-12-17T21:56:22+01:00"
}
'''));
      expect(user.id, 3);
      expect(user.role, UserRole.collector);
      expect(user.createdBy, isNull);
      expect(user.createdAt, DateTime.parse('2026-12-17T21:56:22+01:00'));
    });

    test('fromJson lit created_by ="Super Admin" quand il existe', () {
      final user = AdminUser.fromJson(_json(r'''
{
    "id": 7,
    "name": "Éboueur Nord 1",
    "email": "eboueur.nord@example.test",
    "phone": "+237600000009",
    "role": "collector",
    "sector": { "id": 2, "name": "Secteur Nord", "code": "NRD-01" },
    "is_active": true,
    "must_change_password": true,
    "created_by": "Super Admin",
    "last_login_at": null,
    "created_at": "2026-12-17T21:58:02+01:00"
}
'''));
      expect(user.createdBy, 'Super Admin');
      expect(user.mustChangePassword, isTrue);
    });
  });

  group('TemporaryPasswordResponse', () {
    test('fromJson lit user et temporary_password', () {
      final response = TemporaryPasswordResponse.fromJson(_json(r'''
{
    "user": {
        "id": 7,
        "name": "Éboueur Nord 1",
        "email": "eboueur.nord@example.test",
        "phone": "+237600000009",
        "role": "collector",
        "sector": { "id": 2, "name": "Secteur Nord", "code": "NRD-01" },
        "is_active": true,
        "must_change_password": true,
        "created_by": "Super Admin",
        "last_login_at": null,
        "created_at": "2026-12-17T21:58:02+01:00"
    },
    "temporary_password": "uAGgyhLyXW3T"
}
'''));
      expect(response.user.id, 7);
      expect(response.user.role, UserRole.collector);
      expect(response.user.mustChangePassword, isTrue);
      expect(response.temporaryPassword, 'uAGgyhLyXW3T');
      expect(response.toString(), isNot(contains('uAGgyhLyXW3T')));
    });
  });

  group('GeoPosition / SectorBoundary', () {
    test('fromJson lit [longitude, latitude] dans l\'ordre GeoJSON', () {
      final point = GeoPosition.fromJson(<dynamic>[2.38, 6.36]);
      expect(point.longitude, 2.38);
      expect(point.latitude, 6.36);
      expect(point.toJson(), <double>[2.38, 6.36]);
    });

    test('fromJson accepte des entiers JSON (tolérance num)', () {
      final point = GeoPosition.fromJson(<dynamic>[0, 0]);
      expect(point.longitude, 0.0);
      expect(point.latitude, 0.0);
    });

    test('fromJson lit le Polygon normalisé du serveur', () {
      final boundary = SectorBoundary.fromJson(_json(r'''
{
    "type": "Polygon",
    "coordinates": [
        [
            [2.38, 6.36],
            [2.4, 6.36],
            [2.4, 6.38],
            [2.38, 6.38],
            [2.38, 6.36]
        ]
    ]
}
'''));
      expect(boundary.type, 'Polygon');
      expect(boundary.rings.length, 1);
      expect(boundary.rings.first.length, 5);
      expect(boundary.rings.first.first.longitude, 2.38);
      expect(boundary.rings.first.first.latitude, 6.36);
      expect(boundary.rings.first.last.longitude, boundary.rings.first.first.longitude);
      expect(boundary.rings.first.last.latitude, boundary.rings.first.first.latitude);
    });
  });

  group('CurrentSector', () {
    test('fromJson lit id, name, code et boundary', () {
      final sector = CurrentSector.fromJson(_json(r'''
{
    "id": 1,
    "name": "Secteur Centre",
    "code": "CTR-01",
    "boundary": {
        "type": "Polygon",
        "coordinates": [
            [
                [2.38, 6.36],
                [2.4, 6.36],
                [2.4, 6.38],
                [2.38, 6.38],
                [2.38, 6.36]
            ]
        ]
    }
}
'''));
      expect(sector.id, 1);
      expect(sector.code, 'CTR-01');
      expect(sector.boundary?.type, 'Polygon');
    });

    test('fromJson accepte boundary null (secteur sans périmètre)', () {
      final sector = CurrentSector.fromJson(_json(r'''
{ "id": 3, "name": "Secteur Est", "code": "EST-01", "boundary": null }
'''));
      expect(sector.boundary, isNull);
    });
  });

  group('Sector (vue admin)', () {
    test('fromJson lit description, boundary et compteurs', () {
      final sector = Sector.fromJson(_json(r'''
{
    "id": 1,
    "name": "Secteur Centre",
    "code": "CTR-01",
    "description": null,
    "boundary": {
        "type": "Polygon",
        "coordinates": [
            [
                [2.38, 6.36],
                [2.4, 6.36],
                [2.4, 6.38],
                [2.38, 6.38],
                [2.38, 6.36]
            ]
        ]
    },
    "users_count": 4,
    "reports_count": 3,
    "created_at": "2026-12-17T21:56:20+01:00"
}
'''));
      expect(sector.id, 1);
      expect(sector.description, isNull);
      expect(sector.usersCount, 4);
      expect(sector.reportsCount, 3);
      expect(sector.boundary?.rings.first.length, 5);
      expect(sector.createdAt, DateTime.parse('2026-12-17T21:56:20+01:00'));
    });
  });

  group('SectorChangeRequest (vue éboueur)', () {
    test('fromJson lit from_sector, to_sector et decided_by', () {
      final request = SectorChangeRequest.fromJson(_json(r'''
{
    "id": 1,
    "status": "pending",
    "from_sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
    "to_sector": { "id": 2, "name": "Secteur Nord", "code": "NRD-01" },
    "reason": "Je suis muté au nord de la ville.",
    "decision_note": null,
    "decided_at": null,
    "decided_by": null,
    "created_at": "2026-12-17T21:57:36+01:00"
}
'''));
      expect(request.status, ChangeRequestStatus.pending);
      expect(request.isPending, isTrue);
      expect(request.fromSector?.code, 'CTR-01');
      expect(request.toSector?.code, 'NRD-01');
      expect(request.reason, 'Je suis muté au nord de la ville.');
      expect(request.decisionNote, isNull);
      expect(request.decidedAt, isNull);
      expect(request.decidedBy, isNull);
    });

    test('fromJson lit une demande approuvée (decided_by renseigné)', () {
      final request = SectorChangeRequest.fromJson(_json(r'''
{
    "id": 1,
    "status": "approved",
    "from_sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
    "to_sector": { "id": 2, "name": "Secteur Nord", "code": "NRD-01" },
    "reason": "Je suis muté au nord de la ville.",
    "decision_note": null,
    "decided_at": "2026-12-17T21:58:42+01:00",
    "decided_by": { "id": 1, "name": "Super Admin" },
    "created_at": "2026-12-17T21:57:36+01:00"
}
'''));
      expect(request.status, ChangeRequestStatus.approved);
      expect(request.decidedBy?.name, 'Super Admin');
      expect(request.decidedAt, DateTime.parse('2026-12-17T21:58:42+01:00'));
    });
  });

  group('DeviceToken', () {
    test('fromJson lit id, platform et last_used_at', () {
      final token = DeviceToken.fromJson(_json(r'''
{
    "id": 1,
    "platform": "android",
    "last_used_at": "2026-12-17T21:58:53+01:00"
}
'''));
      expect(token.id, 1);
      expect(token.platform, DevicePlatform.android);
      expect(token.lastUsedAt, DateTime.parse('2026-12-17T21:58:53+01:00'));
    });
  });

  group('MapMarker', () {
    test('fromJson lit color, has_pending_report et sector', () {
      final marker = MapMarker.fromJson(_json(r'''
{
    "id": 4,
    "name": "Ménage Test 1",
    "latitude": 6.3703,
    "longitude": 2.3912,
    "sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
    "color": "red",
    "has_pending_report": true
}
'''));
      expect(marker.id, 4);
      expect(marker.color, MapMarkerColor.red);
      expect(marker.hasPendingReport, isTrue);
      expect(marker.sector?.code, 'CTR-01');
      expect(marker.latLng, <double>[6.3703, 2.3912]);
    });

    test('fromJson lit un marqueur vert', () {
      final marker = MapMarker.fromJson(_json(r'''
{
    "id": 5,
    "name": "Ménage Inscription",
    "latitude": 6.3712,
    "longitude": 2.3915,
    "sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" },
    "color": "green",
    "has_pending_report": false
}
'''));
      expect(marker.color, MapMarkerColor.green);
      expect(marker.hasPendingReport, isFalse);
    });
  });

  group('RouteStart', () {
    test('fromJson lit latitude et longitude', () {
      final start = RouteStart.fromJson(_json(r'{ "latitude": 6.3703, "longitude": 2.3912 }'));
      expect(start.latitude, 6.3703);
      expect(start.longitude, 2.3912);
    });
  });

  group('RouteStep', () {
    test('fromJson lit step, id, household et distance_from_previous_m', () {
      final step = RouteStep.fromJson(_json(r'''
{
    "step": 2,
    "id": 2,
    "household": { "name": "Ménage Inscription", "phone": "+237600000002" },
    "latitude": 6.3712,
    "longitude": 2.3915,
    "distance_from_previous_m": 105,
    "created_at": "2026-12-17T21:57:23+01:00"
}
'''));
      expect(step.step, 2);
      expect(step.id, 2);
      expect(step.household?.name, 'Ménage Inscription');
      expect(step.distanceFromPreviousM, 105);
      expect(step.createdAt, DateTime.parse('2026-12-17T21:57:23+01:00'));
    });
  });

  group('RouteResponse', () {
    test('fromJson lit start, steps, count et total_m', () {
      final route = RouteResponse.fromJson(_json(r'''
{
    "start": { "latitude": 6.3703, "longitude": 2.3912 },
    "steps": [
        {
            "step": 1,
            "id": 1,
            "household": { "name": "Ménage Test 1", "phone": null },
            "latitude": 6.3703,
            "longitude": 2.3912,
            "distance_from_previous_m": 0,
            "created_at": "2026-12-17T21:57:09+01:00"
        },
        {
            "step": 2,
            "id": 2,
            "household": { "name": "Ménage Inscription", "phone": "+237600000002" },
            "latitude": 6.3712,
            "longitude": 2.3915,
            "distance_from_previous_m": 105,
            "created_at": "2026-12-17T21:57:23+01:00"
        }
    ],
    "count": 2,
    "total_m": 105,
    "geometry": [[6.3703, 2.3912], [6.3712, 2.3915]],
    "mode": "road"
}
'''));
      expect(route.start.latitude, 6.3703);
      expect(route.steps.length, 2);
      expect(route.steps.first.id, 1);
      expect(route.steps.last.distanceFromPreviousM, 105);
      expect(route.count, 2);
      expect(route.totalM, 105);
      expect(route.geometry.length, 2);
      expect(route.mode, 'road');
    });

    test('fromJson accepte une tournée vide', () {
      final route = RouteResponse.fromJson(_json(r'''
{
    "start": { "latitude": 6.3703, "longitude": 2.3912 },
    "steps": [],
    "count": 0,
    "total_m": 0,
    "geometry": [],
    "mode": "approximate"
}
'''));
      expect(route.steps, isEmpty);
      expect(route.count, 0);
      expect(route.totalM, 0);
      expect(route.geometry, isEmpty);
      expect(route.mode, 'approximate');
    });

    test('fromJson lit geometry (liste de positions) et mode', () {
      final route = RouteResponse.fromJson(_json(r'''
{
    "start": { "latitude": 6.3670493, "longitude": 2.3579094 },
    "steps": [],
    "count": 0,
    "total_m": 13556,
    "geometry": [[6.367066, 2.357721], [6.36812, 2.358943], [6.37, 2.36]],
    "mode": "road"
}
'''));
      expect(route.geometry.length, 3);
      expect(route.geometry.first, <double>[6.367066, 2.357721]);
      expect(route.geometry.last, <double>[6.37, 2.36]);
      expect(route.mode, 'road');
      expect(route.totalKm, 13.556);
    });

    test('fromJson refuse une position geometry invalide', () {
      expect(
        () => RouteResponse.fromJson(_json(r'''
{
    "start": { "latitude": 6.3703, "longitude": 2.3912 },
    "steps": [],
    "count": 0,
    "total_m": 0,
    "geometry": [[6.3703, 2.3912], [6.3712]],
    "mode": "approximate"
}
''')),
        throwsA(isA<ModelFormatException>()),
      );
    });
  });

  group('AdminStats', () {
    test('fromJson lit les quatre compteurs du secteur', () {
      final stats = AdminStats.fromJson(_json(r'''
{
    "households": 2,
    "collectors": 1,
    "pending_reports": 1,
    "collected_today": 1
}
'''));
      expect(stats.households, 2);
      expect(stats.collectors, 1);
      expect(stats.pendingReports, 1);
      expect(stats.collectedToday, 1);
    });
  });

  group('PageMeta', () {
    test('fromJson lit les quatre champs du bloc meta', () {
      final meta = PageMeta.fromJson(_json(r'''
{ "current_page": 1, "per_page": 15, "last_page": 3, "total": 34 }
'''));
      expect(meta.currentPage, 1);
      expect(meta.perPage, 15);
      expect(meta.lastPage, 3);
      expect(meta.total, 34);
      expect(meta.hasNextPage, isTrue);
    });

    test('hasNextPage est faux sur la dernière page', () {
      final meta = PageMeta.fromJson(_json(r'''
{ "current_page": 2, "per_page": 15, "last_page": 2, "total": 20 }
'''));
      expect(meta.hasNextPage, isFalse);
    });
  });

  group('ValidationError', () {
    test('fromJson lit message et errors', () {
      final error = ValidationError.fromJson(_json(r'''
{
    "message": "La latitude doit être comprise entre -90 et 90. (and 1 more error)",
    "errors": {
        "latitude": [ "La latitude doit être comprise entre -90 et 90." ],
        "longitude": [ "La longitude doit être comprise entre -180 et 180." ]
    }
}
'''));
      expect(error.message, contains('latitude'));
      expect(error.errors?['latitude']?.first, 'La latitude doit être comprise entre -90 et 90.');
      expect(error.errors?['longitude']?.length, 1);
      expect(error.allMessages.length, 2);
    });

    test('fromJson accepte l\'absence de errors (422 métier)', () {
      final error = ValidationError.fromJson(
        _json(r'{ "message": "Le secteur cible doit être différent de votre secteur actuel." }'),
      );
      expect(error.errors, isNull);
      expect(error.allMessages.single, contains('secteur cible'));
    });
  });

  group('HouseholdLocationResponse', () {
    test('fromJson lit latitude, longitude et sector', () {
      final response = HouseholdLocationResponse.fromJson(_json(r'''
{
    "latitude": 6.375,
    "longitude": 2.395,
    "sector": { "id": 1, "name": "Secteur Centre", "code": "CTR-01" }
}
'''));
      expect(response.latitude, 6.375);
      expect(response.longitude, 2.395);
      expect(response.sector?.id, 1);
    });
  });

  group('CollectorLocationResponse', () {
    test('fromJson lit latitude, longitude et expires_in_minutes', () {
      final response = CollectorLocationResponse.fromJson(_json(r'''
{
    "latitude": 6.3705,
    "longitude": 2.391,
    "expires_in_minutes": 10
}
'''));
      expect(response.latitude, 6.3705);
      expect(response.longitude, 2.391);
      expect(response.expiresInMinutes, 10);
    });
  });

  group('CollectResult', () {
    test('fromJson lit id, status, collected_at et collected_by', () {
      final result = CollectResult.fromJson(_json(r'''
{
    "id": 1,
    "status": "collected",
    "collected_at": "2026-12-17T21:57:31+01:00",
    "collected_by": 3
}
'''));
      expect(result.id, 1);
      expect(result.status, ReportStatus.collected);
      expect(result.collectedAt, DateTime.parse('2026-12-17T21:57:31+01:00'));
      expect(result.collectedBy, 3);
    });
  });

  group('DailyReportPoint', () {
    test('fromJson lit une journée de la série (dates Y-m-d)', () {
      final point = DailyReportPoint.fromJson(_json(r'''
{ "date": "2026-12-13", "pending": 1, "collected": 8, "cancelled": 3, "total": 12 }
'''));
      expect(point.date, DateTime.parse('2026-12-13'));
      expect(point.pending, 1);
      expect(point.collected, 8);
      expect(point.cancelled, 3);
      expect(point.total, 12);
    });

    test('fromJson lit aussi les jours sans signalement (zéros)', () {
      final point = DailyReportPoint.fromJson(_json(r'''
{ "date": "2026-12-15", "pending": 4, "collected": 6, "cancelled": 0, "total": 10 }
'''));
      expect(point.cancelled, 0);
      expect(point.total, 10);
    });
  });

  group('Enums du contrat', () {
    test('UserRole.fromApi couvre les quatre rôles', () {
      expect(UserRole.fromApi('super_admin'), UserRole.superAdmin);
      expect(UserRole.fromApi('sector_admin'), UserRole.sectorAdmin);
      expect(UserRole.fromApi('collector'), UserRole.collector);
      expect(UserRole.fromApi('household'), UserRole.household);
    });

    test('ReportStatus.fromApi couvre les trois statuts', () {
      expect(ReportStatus.fromApi('pending'), ReportStatus.pending);
      expect(ReportStatus.fromApi('collected'), ReportStatus.collected);
      expect(ReportStatus.fromApi('cancelled'), ReportStatus.cancelled);
    });

    test('ChangeRequestStatus.fromApi couvre les trois statuts', () {
      expect(ChangeRequestStatus.fromApi('pending'), ChangeRequestStatus.pending);
      expect(ChangeRequestStatus.fromApi('approved'), ChangeRequestStatus.approved);
      expect(ChangeRequestStatus.fromApi('rejected'), ChangeRequestStatus.rejected);
    });

    test('DevicePlatform.fromApi couvre android et ios', () {
      expect(DevicePlatform.fromApi('android'), DevicePlatform.android);
      expect(DevicePlatform.fromApi('ios'), DevicePlatform.ios);
    });

    test('MapMarkerColor.fromApi couvre green et red', () {
      expect(MapMarkerColor.fromApi('green'), MapMarkerColor.green);
      expect(MapMarkerColor.fromApi('red'), MapMarkerColor.red);
    });

    test('une valeur inconnue lève une erreur explicite', () {
      expect(
        () => UserRole.fromApi('moderator'),
        throwsA(isA<UnknownEnumValueException>()),
      );
      try {
        ReportStatus.fromApi('in_progress');
        fail('Une valeur inconnue aurait dû lever une exception.');
      } on UnknownEnumValueException catch (error) {
        expect(error.toString(), contains('in_progress'));
        expect(error.toString(), contains('ReportStatus'));
      }
    });

    test('un mauvais type JSON lève une ModelFormatException', () {
      expect(
        () => SectorRef.fromJson(_json(r'{ "id": true, "name": "X", "code": "Y" }')),
        throwsA(isA<ModelFormatException>()),
      );
    });
  });
}
