<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <title>Réinitialisation du mot de passe</title>
</head>
<body style="font-family: sans-serif; color: #1f2937; line-height: 1.5;">
    <h2>Réinitialisation de votre mot de passe MyTrash</h2>
    <p>Voici votre code à usage unique :</p>
    <p style="font-size: 28px; font-weight: bold; letter-spacing: 6px; color: #2E7D32;">
        {{ $code }}
    </p>
    <p>Ce code expire dans {{ $ttlMinutes }} minutes.</p>
    <p>Si vous n'êtes pas à l'origine de cette demande, vous pouvez ignorer cet e-mail.</p>
</body>
</html>
