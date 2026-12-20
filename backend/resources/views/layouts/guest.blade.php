{{--
    Layout « guest » de Breeze.

    Le composant App\View\Components\GuestLayout rend toujours ce fichier (on ne
    touche pas à app/). Il délègue au layout MyTrash, qui n'utilise ni Tailwind ni
    Vite et sert les polices versionnées.
--}}
@include('layouts.guest-mt')
