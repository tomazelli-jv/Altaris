# ALTARIS · Protótipo 0.1

RPG narrativo, estratégico e personalizável. Projeto-fonte para Godot 4 Standard (configurado e testado em 4.7.2), sem dependências externas. Idioma: português brasileiro.

## Como abrir no Windows
1. Extraia o ZIP para uma pasta, por exemplo `C:\Projetos\Altaris`.
2. Abra o **Godot Engine 4 Standard** (não precisa da edição .NET). Download oficial: https://godotengine.org/download/.
3. No gerenciador de projetos, clique em **Importar**, selecione `Altaris/client/project.godot` e abra o projeto.
4. Pressione **F5** para executar a cena principal. O projeto usa o renderizador Compatibility.
5. No VS Code, abra a pasta `Altaris` inteira. O cliente e a documentação estarão no mesmo repositório.

Não precisa instalar Android Studio, PostgreSQL, .NET SDK ou gerar APK para este protótipo. O Godot poderá solicitar importação inicial dos recursos. O projeto não é um executável Windows nem um APK; requer o editor Godot para executar desta forma.

## Web experimental

O preset Web gera uma versão PWA sem threads e com renderizador Compatibility. Para gerar o pacote e testá-lo localmente, consulte [docs/WEB_DEPLOYMENT.md](docs/WEB_DEPLOYMENT.md). A exportação local foi testada em Chrome desktop; Safari e iPhone ainda precisam de validação real. Os dados do navegador são locais e independentes dos saves Windows.

## Primeiro teste recomendado
- Nova campanha > crie um personagem. Use a distribuição equilibrada para começar rapidamente ou deixe CAR 15 para testar o desconto fixo.
- Aceite a missão e fale com o guarda: teste D20. Visite o mercador e o mercado.
- Vá ao mapa, viaje para a floresta, enfrente a patrulha. Selecione uma habilidade e depois seu alvo. Clique em **Avançar turno** para os demais atores; aliados e inimigos decidem automaticamente. Encerre seu próprio turno quando desejar.
- Explore as ruínas, estude a receita, recolha ingredientes e pratique alquimia. Treine atributos no acampamento. Visite a fortaleza para tentar resolver o conflito.
- Feche o jogo e use **Campanhas salvas** para escolher uma jornada. Uma campanha anterior de slot único aparece como “Campanha anterior”; ao salvá-la, uma cópia em novo slot é criada e o arquivo antigo é preservado.
- No menu, abra a Forja de Campanhas, modifique Varen ou um evento, salve e jogue a versão personalizada. Alterações não modificam uma campanha já salva.

## Organização
```
Altaris/
  client/project.godot       # Projeto a importar no Godot
  client/main.tscn           # Cena de entrada
  client/scenes/main_menu.tscn # Apresentação do menu principal
  client/scripts/main_menu.gd # Menu e arte provisória nativa
  client/scripts/ui_theme.gd # Paleta e tema compartilhado
  client/scripts/game.gd     # Fachada, estado, regras, narrativa e combate
  client/scripts/persistence.gd # Leitura e gravação JSON com cópia anterior
  client/scripts/content_validator.gd # Validação declarativa de campanha
  client/scripts/rules_system.gd # Modificador de atributo
  client/scripts/character_system.gd # Validação e atributos derivados de identidade
  client/scenes/character_creation.tscn # Fluxo de criação em seis etapas
  client/scripts/character_art.gd # Silhuetas provisórias desenhadas pelo Godot
  client/scripts/attribute_emblem.gd # Emblemas geométricos dos atributos
  client/assets/README.md    # Pontos de integração de arte e tipografia
  client/data/character_options.json # Raças e características provisórias
  client/scripts/main.gd     # Interface e formulários
  client/scripts/map_graph.gd # Mapa de nós interativo
  client/data/campaign.json  # Conteúdo padrão
  client/tests/smoke.gd      # Teste headless do Godot
  client/tests/persistence.gd # Testes de arquivos isolados
  docs/                     # GDD original + especificação do protótipo
  shared/                   # Proposta de contratos para multiplayer
  server/                   # Planejamento do backend (não implementado)
  tests/validate_content.py # Validação estática
  AGENTS.md                 # Instruções para Codex
```

## Testes
Na raiz, opcionalmente execute `python tests/validate_content.py` (Python 3). Para os testes reais, no terminal com Godot disponível no PATH, execute:
```
godot --headless --path client --editor --import --quit
godot --headless --path client --script res://tests/smoke.gd
godot --headless --path client --script res://tests/persistence.gd
godot --headless --path client --script res://tests/core_regression.gd
godot --headless --path client --script res://tests/validate_content.gd
godot --headless --path client --script res://tests/menu.gd
godot --headless --path client --script res://tests/characters.gd
godot --headless --path client --script res://tests/gender_appearance.gd
godot --headless --path client --script res://tests/sheet.gd
godot --headless --path client --script res://tests/progression.gd
godot --headless --path client --script res://tests/progression_ui.gd
```
Se o comando `godot` não estiver no PATH, use o caminho absoluto ao executável Godot. O smoke test desativa o salvamento da campanha. O teste de persistência cria e remove apenas um diretório temporário exclusivo em `client/tests`, sem usar os saves reais. Veja as limitações em `docs/ARCHITECTURE.md`.

O menu usa uma composição desenhada pelo Godot. Para experimentar uma ilustração futura, defina `background_texture` na cena `client/scenes/main_menu.tscn`. Em computadores, a tela Configurações alterna entre janela e tela cheia e grava a preferência em `user://altaris_settings.json`. Não há controles de áudio ou escala nesta versão.

## Estado real da versão
Protótipo de código-fonte offline, sem animações ou arte final. Contém campanha de demonstração, escolhas com requisitos e D20, calendário e eventos futuros, relações e reputação simples, mapa de nós, progressão, combate por turnos e PA/fileiras, aliados automáticos, itens, comércio, treinamento, alquimia, sobrevivência simplificada, ressurreição, biblioteca, salvamento e editor de campanha local.

Não implementa ainda: multiplayer online, autenticação, servidor ASP.NET, banco PostgreSQL, mestre em tempo real, votações, chat, separação de grupos, IA narrativa, editor visual de blocos, sistemas universais completos de poderes e profissões, animações e exportação APK. As aptidões raciais e proficiências são um conjunto inicial; o antigo talento permanece narrativo e as características implementadas alteram a vida máxima. O mapa usa geometria de nós e o combate usa cards/barras, não personagens animados. Algumas ações e efeitos do GDD estão representados em versão reduzida. A ambientação medieval de demonstração é provisória. Balanceamento não validado.
