# Coulisse

Le kit d'interface partagé par Platine et Projecteur : couleurs, police Space Grotesk
(enregistrée au premier usage, pas besoin d'`UIAppFonts`), fond de page, titres de rayon, pastilles ; l'en-tête des pages principales ; le rangement par lettre et
sa réglette (`LetterGrid`) ; les rayons qui défilent (`Rail`) ; la barre latérale du Mac et de l'iPad
(`SidebarRow`, `sidebarList()`, `SidebarFooter`). Tout changement d'interface commun aux deux apps se fait ici.

Dans Xcode : *File > Add Package Dependencies…* avec https://github.com/cbrunie/coulisse, puis `import Coulisse`.
