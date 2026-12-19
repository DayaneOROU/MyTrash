<?php

namespace Database\Seeders\Demo;

/**
 * Vivier de noms, prénoms, adresses et téléphones béninois pour la démo.
 *
 * Les tirages passent par mt_rand() : la graine est fixée dans DemoDataSeeder,
 * ce qui rend la génération reproductible d'une exécution à l'autre.
 */
class DemoNames
{
    /** Noms de famille courants au Bénin (sud, région de Cotonou). */
    private const LAST_NAMES = [
        'Houngbo', 'Adjovi', 'Gbaguidi', 'Dossou', 'Zinsou', 'Agbodjan', 'Akpovi',
        'Sossou', 'Hounkpatin', 'Adjanohoun', 'Ahouandjinou', 'Assogba', 'Avodji',
        'Bodjrenou', 'Djossou', 'Ezin', 'Fanou', 'Gandonou', 'Hounkpe', 'Kpade',
        'Lokossou', 'Nago', 'Sagbo', 'Tossou', 'Vignon', 'Zannou', 'Amoussou',
        'Behanzin', 'Dansou', 'Fagbohoun', 'Houngbedji', 'Metonou', 'Noukpo',
        'Sohou', 'Tchibozo', 'Vodounou', 'Yayi', 'Azonhoumon', 'Kiki', 'Ogouyemi',
    ];

    /** Prénoms mixtes, fréquents au Bénin. */
    private const FIRST_NAMES = [
        'Arnaud', 'Brice', 'Chabi', 'Cédric', 'Didier', 'Fabrice', 'Gaston',
        'Hervé', 'Ismaël', 'Josué', 'Karim', 'Lucien', 'Marcel', 'Norbert',
        'Oscar', 'Paulin', 'Raymond', 'Sylvain', 'Thierry', 'Valentin', 'Wilfried',
        'Zacharie', 'Adjoa', 'Ayaba', 'Bénédicte', 'Clarisse', 'Djénéba', 'Esther',
        'Fatou', 'Grâce', 'Honorine', 'Ida', 'Justine', 'Lucresse', 'Mariam',
        'Nadine', 'Noëlla', 'Olive', 'Prudence', 'Rachelle', 'Sandrine',
        'Séraphine', 'Thérèse', 'Victorine', 'Yasmine', 'Yvette', 'Zita',
    ];

    /** Voies secondaires : numéros de rue et axes connus de Cotonou. */
    private const STREETS = [
        'Rue 12.045', 'Rue 12.118', 'Rue 3.112', 'Rue 204', 'Rue 8.021',
        'Rue 4.375', 'Rue 6.140', 'Avenue de la Marina', 'Boulevard Saint-Michel',
        'Avenue de l\'Ouémé', 'Allée des Cocotiers', 'Rue des Palmiers',
        'Rue 11.269', 'Rue 15.012', 'Avenue Steinmetz', 'Rue 2.058',
    ];

    /** Tire un nom de famille au hasard. */
    public static function lastName(): string
    {
        return self::pick(self::LAST_NAMES);
    }

    /** Tire un prénom au hasard. */
    public static function firstName(): string
    {
        return self::pick(self::FIRST_NAMES);
    }

    /** Nom complet au format « Prénom NOM », usage courant au Bénin. */
    public static function fullName(): string
    {
        return self::firstName().' '.mb_strtoupper(self::lastName());
    }

    /** Adresse plausible : voie + quartier. */
    public static function address(string $quartier): string
    {
        return self::pick(self::STREETS).', '.$quartier
            .' — porte '.mt_rand(1, 240).' '.self::pick(['A', 'B', 'C', 'D', 'E']);
    }

    /** Téléphone au format béninois : +229 01 XX XX XX XX. */
    public static function phone(): string
    {
        return sprintf(
            '+229 01 %02d %02d %02d %02d',
            mt_rand(40, 99),
            mt_rand(10, 99),
            mt_rand(10, 99),
            mt_rand(10, 99)
        );
    }

    /**
     * Version ASCII d'un texte, utilisable dans une adresse e-mail.
     */
    public static function slug(string $text): string
    {
        $map = [
            'à' => 'a', 'â' => 'a', 'ä' => 'a', 'á' => 'a', 'ã' => 'a',
            'ç' => 'c', 'é' => 'e', 'è' => 'e', 'ê' => 'e', 'ë' => 'e',
            'î' => 'i', 'ï' => 'i', 'í' => 'i', 'ô' => 'o', 'ö' => 'o',
            'ó' => 'o', 'õ' => 'o', 'ù' => 'u', 'û' => 'u', 'ü' => 'u',
            'ú' => 'u', 'ÿ' => 'y', 'ñ' => 'n', 'œ' => 'oe', 'æ' => 'ae',
        ];

        $text = strtr(mb_strtolower($text), $map);
        $text = preg_replace('/[^a-z0-9]+/', '.', $text) ?? '';

        return trim($text, '.');
    }

    /** Tire un élément au hasard dans un tableau (jamais vide). */
    public static function pick(array $values): mixed
    {
        return $values[mt_rand(0, count($values) - 1)];
    }

    /** Entier aléatoire inclusif. */
    public static function between(int $min, int $max): int
    {
        return mt_rand($min, $max);
    }

    /** Vrai avec la probabilité donnée (0..1). */
    public static function chance(float $probability): bool
    {
        return mt_rand() / mt_getrandmax() < $probability;
    }
}
