#!/usr/bin/env bash
# Capture des réponses réelles de l'API MyTrash (base seedée, serveur local).
#
# Usage :
#   php artisan migrate:fresh --seed
#   APP_DEBUG=false php artisan serve --host=127.0.0.1 --port=8000 &
#   bash docs/capture.sh
#
# Sortie : docs/_captures/<etape>.json (+ <etape>.http contenant le code HTTP).
# Ce script ne modifie aucun code applicatif ; il ne fait qu'appeler l'API.

set -u
cd "$(dirname "$0")/.."

BASE=http://127.0.0.1:8000
OUT=docs/_captures
mkdir -p "$OUT"

SUPER_EMAIL=$(grep '^SUPER_ADMIN_EMAIL=' .env | cut -d= -f2- | tr -d '\r"')
SUPER_PASS=$(grep '^SUPER_ADMIN_PASSWORD=' .env | cut -d= -f2- | tr -d '\r"')

# --- helpers ---------------------------------------------------------------
# req <nom> <méthode> <chemin> <token|-> [corps JSON] [en-têtes curl ...]
req() {
  local name=$1 method=$2 path=$3 token=$4 body=${5-}
  shift 4; [ $# -gt 0 ] && shift

  local -a args=(-s -X "$method" "$BASE$path"
    -H "Accept: application/json" -H "Content-Type: application/json")
  [ "$token" != "-" ] && args+=(-H "Authorization: Bearer $token")
  [ -n "${body-}" ] && args+=(--data-binary @-)
  [ $# -gt 0 ] && args+=("$@")

  local status
  # Le corps passe par stdin : l'argv de Git Bash abîme les caractères UTF-8.
  if [ -n "${body-}" ]; then
    status=$(printf '%s' "$body" | curl "${args[@]}" -D "$OUT/$name.headers" -o "$OUT/$name.body" -w '%{http_code}')
  else
    status=$(curl "${args[@]}" -D "$OUT/$name.headers" -o "$OUT/$name.body" -w '%{http_code}')
  fi
  echo "$status" > "$OUT/$name.http"
  echo "--- $name  ->  HTTP $status"
}

# jget <fichier> <chemin.pointe>
jget() {
  php -r '$d=json_decode((string)@file_get_contents($argv[1]),true);
    foreach(explode(".",$argv[2]) as $p){ $d = is_array($d)&&array_key_exists($p,$d) ? $d[$p] : null; }
    echo is_scalar($d)&&$d!==null ? $d : (is_null($d)?"":json_encode($d));' "$1" "$2"
}

json() { printf '{"%s":"%s"}' "$1" "$2"; }

login_body() { printf '{"email":"%s","password":"%s","device_name":"%s"}' "$1" "$2" "$3"; }

echo "======================= A. Authentification ======================="

req auth-01-login-household POST /api/auth/login - "$(login_body menage1@example.test 'ChangeMe-123' 'flutter-android')"
M=$(jget "$OUT/auth-01-login-household.body" token); echo "token menage=${M:0:12}..."

req auth-02-me GET /api/auth/me "$M"

req auth-03-login-admin-pending POST /api/auth/login - "$(login_body admin.centre@example.test 'ChangeMe-123' 'flutter-android')"
AC_PENDING=$(jget "$OUT/auth-03-login-admin-pending.body" token)

# middleware password.changed : 403 tant que le mot de passe provisoire n'est pas changé
req auth-04-password-changed-403 GET /api/admin/stats "$AC_PENDING"

req auth-05-change-password-admin-new POST /api/auth/change-password "$AC_PENDING" \
  '{"current_password":"ChangeMe-123","password":"Nouveau-2026x","password_confirmation":"Nouveau-2026x"}'

req auth-05b-change-password-wrong-current POST /api/auth/change-password "$AC_PENDING" \
  '{"current_password":"mauvais","password":"Autre-2026x","password_confirmation":"Autre-2026x"}'

req auth-06-login-admin-after POST /api/auth/login - "$(login_body admin.centre@example.test 'Nouveau-2026x' 'flutter-android')"
AC=$(jget "$OUT/auth-06-login-admin-after.body" token)

req auth-07-login-collector-pending POST /api/auth/login - "$(login_body eboueur1@example.test 'ChangeMe-123' 'flutter-ios')"
EC_PENDING=$(jget "$OUT/auth-07-login-collector-pending.body" token)

req auth-08-change-password-collector POST /api/auth/change-password "$EC_PENDING" \
  '{"current_password":"ChangeMe-123","password":"Eboueur-2026x","password_confirmation":"Eboueur-2026x"}'

req auth-09-login-collector POST /api/auth/login - "$(login_body eboueur1@example.test 'Eboueur-2026x' 'flutter-ios')"
EC=$(jget "$OUT/auth-09-login-collector.body" token)

req auth-10-login-superadmin POST /api/auth/login - "$(login_body "$SUPER_EMAIL" "$SUPER_PASS" 'flutter-android')"
SA=$(jget "$OUT/auth-10-login-superadmin.body" token)

req auth-11-login-invalid POST /api/auth/login - "$(login_body menage1@example.test 'mauvais-mot-de-passe' 'flutter')"

req auth-12-me-without-token GET /api/auth/me -

req auth-13-register-household POST /api/auth/register - \
  '{"name":"Ménage Inscription","email":"menage2@example.test","phone":"+237600000002","password":"Inscription-1x","password_confirmation":"Inscription-1x","latitude":6.3712,"longitude":2.3915,"address_note":"Près du marché","device_name":"flutter-android"}'
M2=$(jget "$OUT/auth-13-register-household.body" token)

req auth-14-register-duplicate-email POST /api/auth/register - \
  '{"name":"Doublon","email":"menage1@example.test","password":"Inscription-1x","password_confirmation":"Inscription-1x","latitude":6.3712,"longitude":2.3915}'

req auth-15-register-outside-sector POST /api/auth/register - \
  '{"name":"Hors secteur","email":"hors.secteur@example.test","password":"Inscription-1x","password_confirmation":"Inscription-1x","latitude":48.85,"longitude":2.35}'

req auth-16-register-validation POST /api/auth/register - \
  '{"name":"","email":"pas-un-email","password":"court","password_confirmation":"autre","latitude":95,"longitude":200}'

# Un role_id force par le client est ignore : register ne cree que des menages.
req auth-19-register-role-injection POST /api/auth/register -   '{"name":"Menage Role Force","email":"role.force@example.test","password":"Inscription-1x","password_confirmation":"Inscription-1x","latitude":6.3712,"longitude":2.3915,"role":"super_admin","role_id":1,"sector_id":2}'

req auth-17-logout POST /api/auth/logout "$M2"
req auth-18-me-after-logout GET /api/auth/me "$M2"

echo "======================= B. Ménage ======================="

req hh-01-report-store POST /api/household/reports "$M"
R1=$(jget "$OUT/hh-01-report-store.body" data.id)

req map-01-map-with-pending GET /api/collector/map "$EC"
req hh-02-report-store-conflict POST /api/household/reports "$M"
req hh-03-status GET /api/household/status "$M"
req hh-04-index GET /api/household/reports "$M"
req hh-05-show GET "/api/household/reports/$R1" "$M"
req hh-06-show-not-found GET /api/household/reports/999999 "$M"
req hh-07-location-pending-422 PATCH /api/household/location "$M" '{"latitude":6.3715,"longitude":2.3918}'
req hh-08-location-outside-422 PATCH /api/household/location "$M" '{"latitude":48.85,"longitude":2.35}'
req hh-09-location-validation-422 PATCH /api/household/location "$M" '{"latitude":95,"longitude":200}'

echo "======================= C. Éboueur ======================="

# Deuxième ménage avec signalement : permet de montrer le tri par distance.
req hh2-01-login POST /api/auth/login - "$(login_body menage2@example.test 'Inscription-1x' 'flutter-android')"
M2B=$(jget "$OUT/hh2-01-login.body" token)
req hh2-02-report-store POST /api/household/reports "$M2B"

req col-01-reports-geo GET "/api/collector/reports?latitude=6.3703&longitude=2.3912" "$EC"
req col-02-reports-no-geo GET /api/collector/reports "$EC"
req col-02b-reports-page-2 GET "/api/collector/reports?latitude=6.3703&longitude=2.3912&page=2" "$EC"
req col-15-partial-geo GET "/api/collector/reports?latitude=6.3703" "$EC"
req col-03-route GET "/api/collector/route?latitude=6.3703&longitude=2.3912" "$EC"
req col-04-route-missing-position GET /api/collector/route "$EC"
req col-05-location POST /api/collector/location "$EC" '{"latitude":6.3705,"longitude":2.3910}'
req col-06-collect POST "/api/collector/reports/$R1/collect" "$EC"
req col-07-collect-conflict POST "/api/collector/reports/$R1/collect" "$EC"
req col-08-collect-not-found POST /api/collector/reports/999999/collect "$EC"
req col-09-map GET /api/collector/map "$EC"
req col-10-sector-requests-index GET /api/collector/sector-change-requests "$EC"
req col-11-sector-requests-store POST /api/collector/sector-change-requests "$EC" '{"to_sector_id":2,"reason":"Je suis muté au nord de la ville."}'
SCR=$(jget "$OUT/col-11-sector-requests-store.body" data.id)
req col-12-sector-requests-store-conflict POST /api/collector/sector-change-requests "$EC" '{"to_sector_id":2}'
req col-13-sector-requests-same-sector-422 POST /api/collector/sector-change-requests "$EC" '{"to_sector_id":1}'
req col-14-sector-requests-unknown-sector-422 POST /api/collector/sector-change-requests "$EC" '{"to_sector_id":999}'
echo "SCR=$SCR R1=$R1"

echo "======================= B2. Ménage (suite) ======================="

req hh-10-cancel-collected-409 PATCH "/api/household/reports/$R1/cancel" "$M"
req hh-11-report-store-2 POST /api/household/reports "$M"
R2=$(jget "$OUT/hh-11-report-store-2.body" data.id)
req hh-12-cancel PATCH "/api/household/reports/$R2/cancel" "$M"
req hh-13-cancel-not-found PATCH /api/household/reports/999999/cancel "$M"
req hh-14-status-none GET /api/household/status "$M"
req hh-15-location PATCH /api/household/location "$M" '{"latitude":6.3750,"longitude":2.3950}'
req hh-16-location-another-sector PATCH /api/household/location "$M" '{"latitude":6.3850,"longitude":2.3950}'

echo "======================= D. Administration ======================="

req adm-01-stats-super GET /api/admin/stats "$SA"
req adm-02-stats-sector GET /api/admin/stats "$AC"
req adm-03-reports GET /api/admin/reports "$SA"
req adm-04-reports-filter GET "/api/admin/reports?status=collected&sector_id=1&from=2026-12-01&to=2026-12-31" "$SA"
req adm-05-reports-invalid-status GET "/api/admin/reports?status=foo" "$SA"
req adm-06-households GET /api/admin/households "$AC"
req adm-07-households-search GET "/api/admin/households?search=Menage" "$SA"
req adm-08-household-show GET /api/admin/households/4 "$SA"
req adm-09-household-show-404 GET /api/admin/households/999999 "$SA"

req adm-10-users GET /api/admin/users "$SA"
req adm-11-users-filter GET "/api/admin/users?role=collector&is_active=1" "$SA"
req adm-12-users-invalid-role GET "/api/admin/users?role=foo" "$SA"

req adm-13-user-store POST /api/admin/users "$SA" \
  '{"name":"Éboueur Nord 1","email":"eboueur.nord@example.test","phone":"+237600000009","role":"collector","sector_id":2}'
UNEW=$(jget "$OUT/adm-13-user-store.body" data.user.id)
TMP=$(jget "$OUT/adm-13-user-store.body" data.temporary_password)
req adm-14-user-store-forbidden POST /api/admin/users "$AC" \
  '{"name":"Admin Bis","email":"admin.bis@example.test","role":"sector_admin","sector_id":1}'
req adm-15-user-store-no-sector POST /api/admin/users "$SA" \
  '{"name":"Sans secteur","email":"sans.secteur@example.test","role":"collector"}'
req adm-16-user-store-duplicate POST /api/admin/users "$SA" \
  '{"name":"Doublon","email":"eboueur.nord@example.test","role":"collector","sector_id":2}'

req adm-17-user-show GET "/api/admin/users/$UNEW" "$SA"
req adm-18-user-show-forbidden GET /api/admin/users/1 "$AC"
req adm-19-user-update PUT "/api/admin/users/$UNEW" "$SA" '{"name":"Éboueur Nord 1 bis","phone":"+237600000010","sector_id":2}'
req adm-20-user-update-forbidden PUT "/api/admin/users/$UNEW" "$AC" '{"name":"Pirate"}'

# jeton du compte créé, encore en must_change_password
req adm-21-login-temporary-password POST /api/auth/login - "$(login_body eboueur.nord@example.test "$TMP" 'flutter-android')"
UT=$(jget "$OUT/adm-21-login-temporary-password.body" token)

req adm-22-user-deactivate PATCH "/api/admin/users/$UNEW/deactivate" "$SA"
req adm-23-me-after-deactivation GET /api/auth/me "$UT"
req adm-24-login-after-deactivation POST /api/auth/login - "$(login_body eboueur.nord@example.test "$TMP" 'flutter-android')"
req adm-25-user-activate PATCH "/api/admin/users/$UNEW/activate" "$SA"

req adm-26-user-reset-password POST "/api/admin/users/$UNEW/reset-password" "$SA"
TMP2=$(jget "$OUT/adm-26-user-reset-password.body" data.temporary_password)
req adm-27-me-after-reset GET /api/auth/me "$UT"
req adm-28-login-reset-password POST /api/auth/login - "$(login_body eboueur.nord@example.test "$TMP2" 'flutter-android')"

req adm-29-user-delete DELETE "/api/admin/users/$UNEW" "$SA"
req adm-30-user-show-after-delete GET "/api/admin/users/$UNEW" "$SA"
req adm-31-user-delete-self DELETE /api/admin/users/1 "$SA"

req adm-32-sectors GET /api/admin/sectors "$SA"
req adm-33-sectors-scoped GET /api/admin/sectors "$AC"
req adm-34-sector-show GET /api/admin/sectors/1 "$SA"
req adm-35-sector-store POST /api/admin/sectors "$SA" \
  '{"name":"Secteur Est","code":"EST-01","description":"Zone industrielle","boundary":{"type":"Polygon","coordinates":[[[2.400,6.360],[2.420,6.360],[2.420,6.380],[2.400,6.380],[2.400,6.360]]]}}'
S3=$(jget "$OUT/adm-35-sector-store.body" data.id)
req adm-36-sector-store-duplicate POST /api/admin/sectors "$SA" '{"name":"Secteur Est","code":"EST-01"}'
req adm-37-sector-store-forbidden POST /api/admin/sectors "$AC" '{"name":"Secteur Pirate","code":"PIR-01"}'
req adm-38-sector-store-invalid-boundary POST /api/admin/sectors "$SA" '{"name":"Secteur Point","code":"PNT-01","boundary":{"type":"Point","coordinates":[2.4,6.37]}}'
req adm-39-sector-update PUT "/api/admin/sectors/$S3" "$SA" '{"description":"Zone industrielle est"}'
req adm-40-sector-update-invalid PUT "/api/admin/sectors/$S3" "$SA" '{"boundary":{"type":"Polygon","coordinates":[[[200,6.36],[2.42,6.36],[2.42,6.38]]]}}'
req adm-41-sector-delete-with-users DELETE /api/admin/sectors/1 "$SA"
req adm-42-sector-delete DELETE "/api/admin/sectors/$S3" "$SA"

req adm-43-scr-index GET /api/admin/sector-change-requests "$SA"
req adm-56-reports-scoped-sector GET "/api/admin/reports?sector_id=2" "$AC"
req adm-44-scr-index-filter GET "/api/admin/sector-change-requests?status=pending" "$SA"
req adm-45-scr-index-forbidden GET /api/admin/sector-change-requests "$AC"
req adm-46-scr-approve PATCH "/api/admin/sector-change-requests/$SCR/approve" "$SA"
req adm-47-scr-approve-again PATCH "/api/admin/sector-change-requests/$SCR/approve" "$SA"
req adm-48-collector-after-move GET /api/collector/map "$EC"

req adm-49-scr-store-again POST /api/collector/sector-change-requests "$EC" '{"to_sector_id":1,"reason":"Retour au centre."}'
SCR2=$(jget "$OUT/adm-49-scr-store-again.body" data.id)
req adm-50-scr-reject PATCH "/api/admin/sector-change-requests/$SCR2/reject" "$SA" '{"decision_note":"Effectif suffisant au centre."}'
req adm-51-scr-reject-again PATCH "/api/admin/sector-change-requests/$SCR2/reject" "$SA" '{"decision_note":"doublon"}'

req adm-52-audit-logs GET /api/admin/audit-logs "$SA"
req adm-53-audit-logs-filter GET "/api/admin/audit-logs?action=report.collected&user_id=3" "$SA"
req adm-54-audit-logs-invalid-period GET "/api/admin/audit-logs?from=2026-12-17&to=2026-12-01" "$SA"
req adm-55-audit-logs-forbidden GET /api/admin/audit-logs "$AC"

echo "======================= E. Jetons d'appareil ======================="

req dev-01-store POST /api/device-tokens "$M" '{"token":"fcm-token-menage-1","platform":"android"}'
req dev-02-store-invalid-platform POST /api/device-tokens "$M" '{"token":"fcm-token-x","platform":"windows"}'
req dev-03-store-missing-token POST /api/device-tokens "$M" '{"platform":"ios"}'
req dev-04-store-upsert POST /api/device-tokens "$EC" '{"token":"fcm-token-menage-1","platform":"ios"}'
req dev-05-delete DELETE /api/device-tokens/fcm-token-menage-1 "$EC"
req dev-06-delete-again DELETE /api/device-tokens/fcm-token-menage-1 "$EC"

echo "======================= F. Erreurs transverses ======================="

req err-01-household-on-admin GET /api/admin/stats "$M"
req err-02-collector-on-household GET /api/household/reports "$EC"
req err-03-unknown-route GET /api/inexistant -

# Verrouillage : 5 échecs consécutifs sur menage2 (compte créé à l'étape A)
for i in 1 2 3 4 5; do
  req "err-04-lock-attempt-$i" POST /api/auth/login - "$(login_body menage2@example.test 'mauvais-mot-de-passe' 'flutter')"
done
req err-05-locked-correct-password POST /api/auth/login - "$(login_body menage2@example.test 'Inscription-1x' 'flutter')"

# Limiteur de débit : 11 tentatives sur un e-mail dédié en moins d'une minute
for i in 1 2 3 4 5 6 7 8 9 10 11; do
  req "err-06-throttle-$i" POST /api/auth/login - "$(login_body throttle@example.test 'peu-importe' 'flutter')"
done
echo "UNEW=$UNEW SCR=$SCR SCR2=$SCR2"

echo "======================= G. Cas limites supplémentaires ======================="

req err-07-id-non-numerique GET /api/household/reports/abc "$M"
req err-08-methode-non-autorisee DELETE /api/auth/me "$M"

# Jeton encore valide sur un compte désactivé hors API admin (ex. panneau web) :
# ce 403 n'est atteignable que si les jetons n'ont pas été révoqués.
req err-09-user-store-disabled-case POST /api/admin/users "$SA" \
  '{"name":"Compte Desactive","email":"desactive@example.test","role":"collector","sector_id":1}'
UDIS=$(jget "$OUT/err-09-user-store-disabled-case.body" data.user.id)
TMPD=$(jget "$OUT/err-09-user-store-disabled-case.body" data.temporary_password)
req err-10-login-disabled-case POST /api/auth/login - "$(login_body desactive@example.test "$TMPD" 'flutter')"
UD=$(jget "$OUT/err-10-login-disabled-case.body" token)
php artisan tinker --execute="App\Models\User::where('email','desactive@example.test')->update(['is_active' => false]);" >/dev/null 2>&1
req err-11-token-on-disabled-account GET /api/auth/me "$UD"
req err-12-business-route-on-disabled-account GET /api/collector/reports "$UD"
php artisan tinker --execute="App\Models\User::where('email','desactive@example.test')->update(['is_active' => true]);" >/dev/null 2>&1
req err-13-user-delete-disabled-case DELETE "/api/admin/users/$UDIS" "$SA"

echo "UNEW=$UNEW SCR=$SCR SCR2=$SCR2"

# --- filtres de carte et rôle refusé à la création ---
req adm-57-map-sector-filter GET "/api/admin/map?sector_id=2" "$SA"
req adm-58-map-invalid-sector GET "/api/admin/map?sector_id=abc" "$SA"
req adm-59-user-store-forbidden-role POST /api/admin/users "$SA" \
  '{"name":"Menage Admin","email":"menage.admin@example.test","role":"household","sector_id":1}'

# --- compléments : cloisonnement, throttle d'inscription ---
req adm-60-household-show-non-household GET /api/admin/households/3 "$SA"
req adm-61-sector-show-out-of-scope GET /api/admin/sectors/2 "$AC"

# Limiteur `throttle:10,1` de l'inscription (corps invalide : aucune donnée créée)
for i in 1 2 3 4 5 6 7 8 9 10 11; do
  req "err-14-register-throttle-$i" POST /api/auth/register - '{"name":""}'
done
