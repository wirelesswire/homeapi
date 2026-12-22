# Home services na Raspberry Pi

Stos uruchamia Pi-hole z DHCP, Tailscale oraz monitoring Grafana/Prometheus. Jellyfin działa na serwerze `192.168.1.10`; Prometheus na Pi tylko go monitoruje. `systemd-networkd` utrzymuje jedno stale IP uslugowe i automatycznie przenosi je miedzy Ethernetem a Wi-Fi. Ethernet jest preferowany, a Wi-Fi przejmuje adres po utracie kabla.

## Konfiguracja

Całą konfigurację Pi opisuje Ansible: adresy, pula DHCP i rezerwacje są w `host_vars/raspberry.yml`. Ansible generuje z nich `.env` na Pi, więc tego pliku nie edytuje się ręcznie. Hasła są tylko na Pi, w `/home/user/home-services/secrets.env` (root, chmod 600). Ansible ich nie zapisuje i nie ma ich w repo; wzór jest w `secrets.env.example`.

Playbook uruchamia się na samym Pi, lokalnie. Jednorazowo:

```bash
sudo apt install ansible-core
```

Wdrożenie albo aktualizacja (pierwsze polecenie tylko pokazuje różnice, niczego nie zmienia):

```bash
cd ~/homeapi && git pull && cd raspberry
ansible-playbook site.yml -c local -K --check --diff
ansible-playbook site.yml -c local -K
```

`-K` pyta o hasło sudo. Kontenery z niezmienioną konfiguracją nie są restartowane. Zmiany sieci (failover Ethernet/Wi-Fi) zaczynają działać dopiero po `sudo reboot`, żeby nie zerwać sesji SSH; playbook mówi, kiedy restart jest potrzebny.

Przy pierwszym uruchomieniu na starszej instalacji playbook sam przenosi hasła z dawnego `.env` do `secrets.env`. Na czystym Pi trzeba najpierw utworzyć `secrets.env` ze wzoru. Dla pierwszego logowania Tailscale bez klucza wykonaj po starcie:

```bash
docker exec -it tailscale tailscale up --accept-dns=false --hostname=raspberry-home
```

### DHCP obok Funboxa

DHCP w Funboxie nie da się wyłączyć. Jego pula jest zawężona do `192.168.1.2–192.168.1.3`, a oba adresy są przypisane na stałe do nieistniejących MAC (`02:00:00:00:00:02`, `02:00:00:00:00:03`), więc Funbox nie ma czego zaoferować. Pi-hole jest `dhcp-authoritative`, ma `rapid-commit` i loguje DHCP. Jeśli klient dostał adres z Funboxa, `ipconfig /all` pokaże `DHCP Server: 192.168.1.1`.

## Administracja

Zainstalowany kontroler znajduje się w katalogu wskazanym przez `BASE_DIR` (domyślnie `~/home-services`):

```bash
sudo ~/home-services/home-services.sh status
sudo ~/home-services/home-services.sh diagnose
sudo ~/home-services/home-services.sh update
sudo ~/home-services/home-services.sh stop
sudo ~/home-services/home-services.sh uninstall
sudo ~/home-services/home-services.sh purge
```

`uninstall` usuwa usługi systemd i kontenery, ale zachowuje dane. `purge` wymaga wpisania `USUN-DANE` i usuwa katalog deploymentu.

Grafana jest dostępna na `http://192.168.1.14:3000`. Prometheus i exportery nasłuchują wyłącznie na loopbackie hosta.

## Testy

```bash
bash -n ./*.sh monitoring/*.sh tests/*.sh
bash ./tests/test-config.sh
bash ./tests/test-validate.sh
ansible-playbook site.yml --syntax-check
ansible-lint site.yml tests/validate.yml
```
