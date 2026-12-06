# HUD-Aufbau

Stand nach der Rückmeldung vom 05.12.2026 (Entscheidung: Seitenleiste mit
Icons).

| Bereich | Inhalt |
|---|---|
| Kopfleiste links | Geld, Uhr (Wochentag, Tag, Uhrzeit) |
| Kopfleiste rechts | Tragekorb mit Werkzeugen und Ablegen-Hinweis; darunter der Tagesbericht am Abend |
| Seitenleiste links | Icons mit Tooltip: Walts Liste, Walts Brief, Walts Mappe (sobald es Papiere gibt), Album (nach dem ersten Foto), Buch, Betrieb (pulsiert, wenn die nächste Stufe bereitsteht); abgesetzt Fotomodus [P] ([photo-mode](photo-mode.md)), Bauen [B] und Menü [Esc]. Im Baumodus ausgeblendet. |
| Notizzettel | rechts neben der Leiste; Klick auf „Notizen“ oder Taste N klappt ihn auf eine Zeile ein |
| Meldungen | klein und halbtransparent unten rechts, höchstens vier, verschwinden von selbst |
| Sprechblasen | klein, leicht transparent, über der Figur; von den Angestellten spricht immer nur einer; Blasen liegen unter Briefen und Büchern |
| Steuerungshilfe | unten links, klein und blass |
| Aktionshinweis | unten in der Mitte (unverändert) |

Icons: eigene SVGs in `assets/ui/icons/` (keine fremden Lizenzen).
Technik: `scripts/ui/EconomyHud.gd`, `ui/hud/EconomyHud.tscn`,
`scripts/ui/TaskNotes.gd`, `scripts/ui/FeedbackToast.gd`.
