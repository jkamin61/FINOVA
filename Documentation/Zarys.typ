#import "!setup.typ": setup
#show: setup

= Zarys projektu

Aplikacja webowa umożliwiająca przedsiębiorstwom centralne zarządzanie rachunkami bankowymi w różnych walutach, analizowanie przepływów pieniężnych oraz automatyzację rozliczeń.

*Cel:* Stworzenie jednego systemu pozwalającego przedsiębiorstwu kontrolować finanse prowadzone w wielu bankach i walutach, automatyzować import danych i rozliczanie faktur oraz ograniczyć ręczną pracę w arkuszach kalkulacyjnych.

== Główne funkcjonalności

=== Zarządzanie rachunkami bankowymi
Dodawanie rachunków w różnych bankach i walutach, podgląd sald oraz historii transakcji.

System powinien umożliwiać:
- Dodawanie, edytowanie i archiwizowanie rachunków bankowych.
- Przypisywanie rachunków do banków oraz określanie ich waluty.
- Przechowywanie informacji o saldach i historii transakcji -- z opcją przypisania faktury do transakcji.
- Przeglądanie transakcji z możliwością filtrowania według rachunku, daty, kwoty i waluty.
- Prezentowanie zbiorczego zestawienia środków przedsiębiorstwa.
- Aktualizowanie sald na podstawie zaimportowanych danych bankowych (nie przewiduje się automatycznego pobierania sald z banków w czasie rzeczywistym).

=== Import wyciągów bankowych
Obsługa formatów CSV i MT940 (jako podstawa), automatyczne przetwarzanie plików za pomocą Spring Batch, walidacja oraz wykrywanie duplikatów.

Aplikacja będzie obsługiwać import wyciągów, zapewniając:
- Przesyłanie plików przez interfejs WWW.
- Obsługę różnych struktur plików CSV.
- Odczytywanie i walidację danych o transakcjach.
- Ujednolicanie danych pochodzących z różnych banków.
- Wykrywanie zduplikowanych rekordów.
- Zapisywanie poprawnych transakcji do bazy danych.
- Rejestrowanie błędów i historii importów.
- Wyświetlanie statusu i wyniku przetwarzania pliku.

=== Obsługa walut
Pobieranie kursów przez API banków, przeliczanie sald na walutę bazową firmy oraz symulowanie kosztów przewalutowania.

- Przechowywanie rachunków i transakcji w różnych walutach.
- Pobieranie aktualnych i historycznych kursów walut z API banków z różnych krajów.
- Przeliczanie sald na walutę bazową przedsiębiorstwa.
- Przeglądanie historii kursów.
- Symulowanie kosztów przewalutowania wskazanej kwoty przy użyciu wybranego kursu.

=== Analiza finansowa
Zestawienia wpływów i wydatków, monitorowanie przepływów pieniężnych oraz prezentacja danych na dashboardzie.

Aplikacja będzie udostępniać panel prezentujący sytuację finansową przedsiębiorstwa. Przewiduje się następujące zestawienia:
- Łączna wartość środków w walucie bazowej.
- Suma wpływów i wydatków w wybranym okresie.
- Zestawienie przeterminowanych należności.
- Transakcje, do których nie udało się przypisać faktur.

Użytkownik będzie mógł generować raporty dla wybranego przedziału czasowego oraz eksportować je do plików PDF, XLSX itd.

=== Obsługa faktur
Ręczne dodawanie i import faktur z plików.

- Ręczne wprowadzanie faktur (pojedynczo oraz zbiorczo, np. na podstawie nazw przelewów).
- Przechowywanie danych kontrahentów.
- Rejestrowanie kwot, walut, dat wystawienia i terminów płatności.
- Przeglądanie faktur według statusu rozliczenia.
- Identyfikowanie faktur przeterminowanych.
- Obsługa całkowitych i częściowych płatności.

=== Raportowanie
Generowanie raportów finansowych oraz zestawień sald, transakcji, nierozliczonych faktur itp.

=== Zarządzanie użytkownikami
Konta firmowe, role oraz uprawnienia.

== Przykładowy scenariusz działania

Przedsiębiorstwo posiada dwa rachunki bankowe: jeden prowadzony w PLN, drugi w EUR. Pracownik importuje do aplikacji dwa wyciągi bankowe oraz zestawienie faktur.

System:
+ Odczytuje i przetwarza pliki bankowe.
+ Weryfikuje poprawność rekordów oraz identyfikuje duplikaty.
+ Zapisuje transakcje w bazie danych.
+ Aktualizuje informacje o saldach rachunków.
+ Pobiera kurs EUR/PLN i oblicza łączną wartość środków w PLN.
+ Dopasowuje otrzymane przelewy do faktur.
+ Wykrywa faktury nieopłacone i rozliczone częściowo.
+ Przygotowuje zestawienie finansowe przedsiębiorstwa.

== Oczekiwany rezultat

Rezultatem pracy będzie działająca aplikacja internetowa z relacyjną bazą danych SQL Server, umożliwiająca przedsiębiorstwu centralne zarządzanie informacjami finansowymi pochodzącymi z wielu rachunków bankowych.

System zostanie wdrożony w środowisku testowym, a jego działanie będzie można zaprezentować na przygotowanych danych demonstracyjnych.

== Technologie
_Ostateczny wybór technologii wraz z uzasadnieniem zostanie przedstawiony w części projektowej._

- *Frontend:* React, TypeScript
- *Backend:* Java, Spring Boot, Spring Batch
- *Baza danych:* SQL Server, T-SQL
- *Konteneryzacja:* Docker
- *Kontrola wersji:* Git
