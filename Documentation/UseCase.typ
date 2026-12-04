#import "!setup.typ": setup
#show: setup

#let uc-card(
  actor: [],
  goal: [],
  preconditions: [],
  main-flow: [],
  alt-flows: [],
  postconditions: [],
) = {
  show table.cell.where(x: 0): set par(justify: false)
  show table.cell.where(x: 0): set text(hyphenate: false)
  table(
    columns: (3.8cm, 1fr),
    align: (left + top, left + top),
    inset: 6pt,
    stroke: 0.5pt + luma(190),
    fill: (x, y) => if x == 0 { luma(245) } else { none },
    [*Aktor*], actor,
    [*Cel*], goal,
    [*Warunki początkowe*], preconditions,
    [*Scenariusz główny*], main-flow,
    [*Scenariusze alternatywne / wyjątki*], alt-flows,
    [*Warunki końcowe*], postconditions,
  )
}

= Przypadki użycia

Główne przypadki użycia systemu *FINOVA*. Obejmują pełny cykl pracy z finansami wielowalutowymi: konfigurację rachunków, import danych, uzgadnianie płatności z fakturami, analizę wielowalutową oraz zarządzanie dostępem w organizacji.

#{
  show table.cell: set par(justify: false)
  table(
    columns: (auto, 1fr, auto),
    align: (left + horizon, left + horizon, left + horizon),
    inset: 6pt,
    stroke: 0.5pt + luma(190),
    fill: (_, y) => if y == 0 { luma(238) } else { none },
    [*ID*], [*Nazwa przypadku użycia*], [*Główny aktor*],
    [UC-01], [Dodanie rachunku i punktu salda], [Pracownik finansowy / Administrator],
    [UC-02], [Import wyciągu bankowego], [Pracownik finansowy],
    [UC-03], [Import faktur należnościowych], [Pracownik finansowy],
    [UC-04], [Automatyczne uzgodnienie wpływów z fakturami], [Pracownik finansowy / System],
    [UC-05], [Ręczne przypisanie / cofnięcie alokacji], [Pracownik finansowy],
    [UC-06], [Dashboard i raport wielowalutowy], [Użytkownik / Zarząd],
    [UC-07], [Zarządzanie członkami organizacji], [Administrator organizacji],
  )
}

== UC-01 -- Dodanie rachunku i punktu salda

#uc-card(
  actor: [Pracownik działu finansowego lub Administrator organizacji.],
  goal: [Zarejestrowanie nowego rachunku bankowego przedsiębiorstwa, powiązanego z bankiem i walutą, oraz określenie początkowego punktu salda, na podstawie którego aktualizowany będzie dalszy stan środków.],
  preconditions: [
    - Użytkownik jest uwierzytelniony w systemie i należy do aktywnej organizacji.
    - Użytkownik posiada uprawnienia do zarządzania rachunkami bankowymi.
  ],
  main-flow: [
    + Użytkownik przechodzi do modułu rachunków bankowych i wybiera akcję dodania nowego rachunku.
    + Użytkownik wprowadza dane rachunku: nazwę, numer rachunku, bank oraz walutę rachunku (np. PLN, EUR).
    + Użytkownik definiuje saldo (kwotę salda oraz datę odniesienia) lub importuje punkt salda z wyciągu bankowego.
    + System waliduje poprawność formatu numeru rachunku, unikalność rachunku w obrębie organizacji oraz poprawność wartości salda i waluty.
    + System zapisuje rachunek oraz punkt salda w bazie danych SQL Server.
    + System wyświetla potwierdzenie i uwzględnia nowy rachunek w zestawieniu środków przedsiębiorstwa.
  ],
  alt-flows: [
    - *A1 -- Błąd walidacji lub duplikat numeru rachunku:* System odrzuca zapis i informuje co nie przeszło walidacji.
    - *A2 -- Edycja lub archiwizacja rachunku:* Z poziomu listy rachunków użytkownik może zaktualizować dane rachunku, przywrócić stan rachunku, dodać kolejny punkt salda albo zarchiwizować nieużywany rachunek z zachowaniem jego historii transakcji.
  ],
  postconditions: [Rachunek bankowy oraz jego punkt salda są zapisane w bazie danych, a rachunek jest dostępny do importu wyciągów i raportowania.],
)

== UC-02 -- Import wyciągu bankowego

#uc-card(
  actor: [Pracownik działu finansowego.],
  goal: [Przesłanie pliku wyciągu bankowego (CSV lub MT940), jego walidacja, ujednolicenie danych, odfiltrowanie duplikatów oraz zapis poprawnych transakcji i aktualizacja salda rachunku.],
  preconditions: [
    - Użytkownik jest zalogowany i posiada uprawnienia do importu wyciągów.
    - Docelowy rachunek bankowy został wcześniej utworzony w systemie (UC-01).
  ],
  main-flow: [
    + Użytkownik przechodzi do sekcji importu wyciągów w interfejsie WWW, wskazuje rachunek i przesyła plik w formacie CSV lub MT940.
    + System rejestruje wpis w historii importów i uruchamia zadanie przetwarzania.
    + System odczytuje plik, mapuje strukturę pliku konkretnego banku do ujednoliconego modelu transakcji i waliduje poszczególne rekordy.
    + System sprawdza rekordy pod kątem duplikatów względem transakcji istniejących już w bazie danych.
    + Poprawne, unikalne transakcje są zapisywane w bazie danych, a system aktualizuje informacje o saldzie rachunku.
    + System zapisuje wynik i ewentualne błędy w historii importów oraz wyświetla użytkownikowi status i podsumowanie przetwarzania.
  ],
  alt-flows: [
    - *A1 -- Nieobsługiwany lub uszkodzony plik:* System przerywa przetwarzanie, zapisuje błąd w historii importów i informuje użytkownika o przyczynie niepowodzenia.
    - *A2 -- Częściowe błędy lub duplikaty w pliku:* Niepoprawne wiersze są pomijane oraz rejestrowane w logu błędów importu, a poprawne transakcje trafiają do bazy danych.
  ],
  postconditions: [Ujednolicone transakcje z wyciągu są zapisane w bazie, saldo rachunku zostało zaktualizowane, a pełna historia i log błędów (o ile owe się pojawiły) importu są dostępne do wglądu.],
)

== UC-03 -- Import faktur należnościowych

#uc-card(
  actor: [Pracownik działu finansowego.],
  goal: [Zbiorcze zaimportowanie faktur należnościowych z pliku w celu monitorowania należności i ich rozliczania z przelewami.],
  preconditions: [
    - Użytkownik jest zalogowany i posiada uprawnienia do zarządzania fakturami.
    - Przygotowany jest plik z zestawieniem faktur w obsługiwanym formacie.
  ],
  main-flow: [
    + Użytkownik przechodzi do modułu faktur i wybiera opcję importu zestawienia faktur z pliku.
    + Użytkownik przesyła plik przez interfejs.
    + System odczytuje i waliduje rekordy faktur oraz dane kontrahentów.
    + System dopasowuje kontrahentów do istniejącej bazy lub zakłada nowe rekordy kontrahentów oraz wykrywa potencjalne duplikaty faktur.
    + System zapisuje poprawne faktury w bazie danych z początkowym statusem rozliczenia, oznaczając faktury po terminie płatności jako przeterminowane.
    + System prezentuje podsumowanie importu wraz z listą zaimportowanych pozycji oraz ewentualnych błędów.
  ],
  alt-flows: [
    - *A1 -- Ręczne dodawanie faktur:* Użytkownik wprowadza faktury ręcznie przez formularz (pojedynczo lub zbiorczo).
    - *A2 -- Błędne wiersze lub zduplikowany numer faktury:* System pomija błędne bądź zduplikowane pozycje, zapisuje przyczyny odrzucenia w raporcie importu i nie nadpisuje istniejących faktur.
  ],
  postconditions: [Faktury należnościowe oraz dane kontrahentów są zapisane w systemie ze statusami rozliczenia, gotowe do uzgadniania z wpływami.],
)

== UC-04 -- Automatyczne uzgodnienie wpływów z fakturami

#uc-card(
  actor: [Pracownik działu finansowego lub System (automatyczne po imporcie).],
  goal: [Automatyczne dopasowanie otrzymanych przelewów bankowych do otwartych faktur należnościowych, utworzenie alokacji płatności (całkowitych lub częściowych) oraz identyfikacja faktur nieopłaconych i nierozpoznanych wpływów.],
  preconditions: [
    - W bazie danych istnieją nierozliczone transakcje wpływów (UC-02).
    - W bazie danych istnieją otwarte lub częściowo rozliczone faktury należnościowe (UC-03).
  ],
  main-flow: [
    + Użytkownik lub system uruchamia proces automatycznego uzgadniania.
    + System pobiera pulę niezaalokowanych wpływów bankowych oraz otwartych faktur należnościowych.
    + Mechanizm dopasowania porównuje transakcje z fakturami według zdefiniowanych reguł zgodności.
    + Dla jednoznacznych dopasowań system tworzy alokacje łączące przelewy z fakturami i zapisuje je w bazie danych.
    + System aktualizuje statusy faktur oraz pozostałą kwotę do rozliczenia.
    + System prezentuje podsumowanie uzgodnienia, wskazując dopasowane płatności oraz listę transakcji wymagających ręcznej korekty.
  ],
  alt-flows: [
    - *A1 -- Płatność częściowa:* Gdy kwota przelewu jest niższa niż należność faktury, system tworzy częściową alokację i ustawia status faktury na rozliczona częściowo.
    - *A2 -- Brak jednoznacznego dopasowania:* Jeśli tytuł przelewu nie wskazuje faktury lub pasuje wiele dokumentów, system nie tworzy alokacji i pozostawia transakcję na liście nieprzypisanych wpływów do obsługi w UC-05.
  ],
  postconditions: [Rozpoznane wpływy są powiązane z fakturami, statusy rozliczeń są aktualne, a nieprzypisane transakcje są wyodrębnione do ręcznej weryfikacji.],
)

== UC-05 -- Ręczne przypisanie / cofnięcie alokacji

#uc-card(
  actor: [Pracownik działu finansowego.],
  goal: [Ręczne przypisanie transakcji bankowej do jednej lub wielu faktur albo cofnięcie istniejącej alokacji w przypadku korekty lub błędu dopasowania.],
  preconditions: [
    - Użytkownik jest zalogowany i posiada uprawnienia do rozliczania transakcji i faktur.
    - W systemie istnieją transakcje wymagające przypisania lub alokacje wymagające korekty.
  ],
  main-flow: [
    + Użytkownik otwiera listę nieprzypisanych transakcji.
    + Użytkownik wybiera transakcję, wskazuje docelowe faktury i określa kwotę alokacji.
    + System weryfikuje poprawność przypisania.
    + System zapisuje nową alokację w bazie danych.
    + System przelicza status rozliczenia powiązanej faktury oraz pozostałą niezaalokowaną kwotę transakcji.
  ],
  alt-flows: [
    - *A1 -- Cofnięcie alokacji:* Użytkownik wskazuje istniejącą alokację i wybiera opcję jej cofnięcia. System usuwa alokację, a następnie przywraca dostępną kwotę transakcji i ponownie wyznacza status faktury.
  ],
  postconditions: [Alokacje, nierozliczone kwoty transakcji oraz statusy faktur pozostają w pełni spójne w bazie danych.],
)

== UC-06 -- Dashboard i raport wielowalutowy

#uc-card(
  actor: [Użytkownik biznesowy, Pracownik działu finansowego lub Zarząd.],
  goal: [Monitorowanie sytuacji finansowej firmy w walucie bazowej na dashboardzie, symulowanie kosztów przewalutowania oraz generowanie i eksport raportów finansowych.],
  preconditions: [
    - Użytkownik jest zalogowany do organizacji z określoną walutą bazową.
    - W systemie znajdują się dane o rachunkach, transakcjach lub fakturach.
  ],
  main-flow: [
    + Użytkownik otwiera dashboard analizy finansowej i wybiera przedział czasowy.
    + System pobiera aktualne i historyczne kursy walut z API banków i przelicza salda oraz przepływy na walutę bazową przedsiębiorstwa.
    + System wyświetla kluczowe zestawienia: łączną wartość środków w walucie bazowej, sumę wpływów i wydatków w wybranym okresie, zestawienie przeterminowanych należności oraz transakcje bez przypisanych faktur.
    + Użytkownik wybiera opcję wygenerowania raportu finansowego za wskazany okres oraz format eksportu (PDF lub XLSX).
    + System generuje dokument raportu i udostępnia go użytkownikowi do pobrania.
  ],
  alt-flows: [
    - *A1 -- Symulacja przewalutowania i historia kursów:* Użytkownik przechodzi do widoku kursów walut, przegląda historię notowań i uruchamia symulację kosztów przewalutowania wskazanej kwoty przy użyciu wybranego kursu.
  ],
  postconditions: [Użytkownik otrzymuje aktualny wielowalutowy obraz finansów przedsiębiorstwa.],
)

== UC-07 -- Zarządzanie członkami organizacji

#uc-card(
  actor: [Administrator organizacji.],
  goal: [Tworzenie i obsługa kont firmowych w ramach organizacji, nadawanie oraz modyfikowanie ról i uprawnień członków, a także odbieranie dostępu nieaktywnym użytkownikom.],
  preconditions: [
    - Użytkownik jest zalogowany i posiada rolę Administratora danej organizacji.
  ],
  main-flow: [
    + Administrator otwiera panel zarządzania członkami organizacji.
    + System wyświetla listę obecnych użytkowników organizacji wraz z ich rolami i statusem konta.
    + Administrator wybiera opcję dodania nowego członka organizacji, podaje dane konta firmowego i przypisuje mu odpowiednią rolę.
    + System waliduje dane i zapisuje użytkownika wraz z rolą w bazie danych.
    + System aktualizuje listę członków i egzekwuje nadane uprawnienia przy kolejnych żądaniach użytkownika.
  ],
  alt-flows: [
    - *A1 -- Zmiana roli użytkownika:* Administrator zmienia rolę istniejącego członka; nowy zakres uprawnień zaczyna obowiązywać po zapisaniu zmiany.
    - *A2 -- Dezaktywacja lub usunięcie członka:* Administrator odbiera dostęp wybranemu użytkownikowi przy zachowaniu historii wykonanych wcześniej operacji.
    - *A3 -- Ochrona ostatniego administratora:* Próba usunięcia lub degradacji jedynego administratora w organizacji zostaje zablokowana wraz z odpowiednim komunikatem.
  ],
  postconditions: [Skład organizacji oraz przypisane role i uprawnienia są zaktualizowane w bazie danych.],
)
