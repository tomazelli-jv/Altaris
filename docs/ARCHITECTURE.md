# Arquitetura técnica — 0.1

## Implementado
- Godot 4 Standard + GDScript, renderizador GL Compatibility, interface baseada em Control/containers, janela redimensionável.
- `game.gd`: motor de regras local com estado de sessão, dados RNG, validação, efeitos declarativos e persistência JSON. `main.gd`: renderização e comandos de interface. `map_graph.gd`: grafo de rotas.
- `campaign.json`: conteúdo declarativo. O editor altera uma cópia, valida referências e grava `user://altaris_campaign.json`. O save inclui uma cópia da campanha usada; edições posteriores não alteram sessões existentes.
- `user://altaris_slot_<id>.json` contém metadados e estado por jornada (formato externo 2; estado versão 1); `user://altaris_library.json` mantém identidades. O arquivo legado `altaris_save.json` é lido sem ser apagado e uma gravação posterior cria outro slot. Gravações usam temporário e preservam uma cópia do arquivo anterior. Não há nuvem ou contas.

## Direção online (não implementada)
ASP.NET Core/C#, PostgreSQL e canal em tempo real. Validar primeiro a integração SignalR com Godot Standard e Android; se não for adequada, avaliar WebSocket nativo. Criar sessão, entrar por código, autenticar, sincronizar snapshots e comandos, autorizar papel do mestre, tratar idempotência/reconexão e privacidade. O servidor deve validar o turno e resolver dados e efeitos; o cliente nunca envia o resultado escolhido de um D20. `shared/command.example.json` é uma proposta de envelope, não API ativa.

A estratégia de paridade das regras locais (GDScript) e online (C#) exige decisão e testes de conformidade antes de duplicar código. Não pressupor compartilhamento direto de implementação entre linguagens. Animações futuras observarão eventos de combate sem interferir no cálculo de resultados. Em versões futuras, decompor `game.gd` em serviços coesos e versionar dados e contratos.

## Auditoria de estabilização

O motor local concentra regras, narrativa, combate, estado e persistência em `game.gd`; a separação da interface existe, mas esses domínios ainda não são serviços independentes. A interface também modifica diretamente algumas estruturas de estado, portanto o projeto ainda não é uma fronteira de comandos pronta para servidor autoritativo. O conteúdo é JSON declarativo; sua validação no editor não equivale a validação completa de dados arbitrários ou saves corrompidos.

O teste de fumaça executado com Godot 4.7.2 passou com 39 verificações. A importação e a inicialização headless terminaram com código zero, mas o ambiente não permitiu gravar configurações e logs do Godot e informou falha ao ler certificados. Persistência real, interface visual, Android e interações manuais continuam a validar. O teste desativa a persistência da campanha e não apaga saves.

## Consolidação parcial do núcleo

`persistence.gd` centraliza leitura e gravação JSON; `game.gd` continua coordenando estado, regras, narrativa, combate e inventário. `rules_system.gd` contém o modificador de atributo e `content_validator.gd` verifica parte da estrutura e das referências das campanhas. A abertura de eventos agendados passou para o motor. Os slots exibem nome, personagem e datas, e a exclusão exige confirmação.

O salvamento em combate é recusado e a interface informa essa restrição: se o jogo for fechado durante uma batalha, a retomada usa o último estado salvo fora dela. Saves legados em combate também são recusados sem alteração do arquivo original. A leitura procura backups quando o principal está ausente ou inválido e só aceita cópias que passam na validação disponível; não substitui automaticamente o original. Temporários abandonados são ignorados e preservados. Por padrão são mantidos até três backups por arquivo após uma gravação bem-sucedida (`backup_limit`); cópias de slots excluídos permanecem no disco, mas uma marca `.deleted` impede sua restauração automática. Não há garantia de durabilidade em falha de energia ou de restauração perfeita após falha do sistema de arquivos.

Pendências prioritárias: validação completa de todos os campos aninhados e de chaves JSON duplicadas; validação equivalente para todas as referências e para futuros modelos de receitas, comerciantes e NPCs; cobertura de todos os caminhos de combate, inventário e falhas de disco; verificar fluxos visuais e editor. O validador GDScript não substitui integralmente o Python: não verifica todos os caminhos `res://`. Transferência livre entre inventários, múltiplos espaços de equipamento e vários sistemas do GDD ainda não estão implementados. A configuração declara Godot 4.7; versões anteriores não foram verificadas.

No ambiente da consolidação, `python.exe` apontava para um alias de execução de zero bytes em `WindowsApps`, sem interpretador ou launcher `py` encontrado; o validador Python não pôde ser executado. A importação e inicialização headless retornaram código zero, com erros de acesso aos logs/configurações e ao repositório de certificados nesse ambiente.

## Apresentação do menu

`main_menu.tscn` e `main_menu.gd` desenham o fundo provisório e emitem intenções de navegação; `main.gd` coordena os fluxos existentes. `ui_theme.gd` centraliza a paleta e estilos nativos. A composição aceita uma textura de fundo opcional. O tamanho de referência muda entre retrato e paisagem; o menu usa rolagem em áreas menores. A preferência de tela cheia é um arquivo separado dos saves de campanha. Os testes de captura visual usam uma pasta fornecida explicitamente e não os salvamentos reais.

## Identidade de personagem

`character_creation.tscn` e `character_creation.gd` mantêm um rascunho separado do estado do jogo e emitem a confirmação ao coordenador. `character_system.gd` valida atributos, classe, raça e características e calcula os atributos derivados. As definições provisórias em `character_options.json` incluem quatro raças narrativas e quatro características com efeitos de +5 ou −5 na vida máxima. O orçamento inicial é zero e permite uma desvantagem; esses parâmetros estão nos dados. O talento antigo continua como registro narrativo, sem efeito.

Na apresentação da criação, `character_art.gd` desenha a arte provisória de classe e `attribute_emblem.gd` desenha emblemas dos atributos. Os retratos de raça e gênero são registrados em `character_options.json` e carregados pela interface a partir de `assets/art/races/`; a ausência de imagem resulta em apresentação tipográfica. O motor valida gênero e retrato nas identidades com `appearance_version` 1; identidades antigas sem esse marcador continuam aceitas sem conversão automática. Gênero não altera as regras de combate. A seleção de classe usa composição em duas colunas em paisagem; características e diário também se adaptam à largura. Os títulos solicitam uma fonte serifada do sistema; ainda não existe uma família de fontes própria incorporada com licença de distribuição verificada. Consulte `client/assets/README.md` para os pontos de substituição de arte.

Novos campos e ID são aditivos. Entradas antigas recebem padrões e um ID determinístico em memória; editar, duplicar ou excluir grava a biblioteca com esses IDs, preservando a cópia anterior pelo mecanismo existente. O save de campanha conserva uma cópia independente da identidade; saves antigos não exigem alteração de formato. A seleção de classe continua flexível no motor. O editor de campanhas ainda não administra raças, características ou os campos opcionais `allowed_races`, `allowed_classes` e `allowed_traits`; requisitos e efeitos arbitrários definidos pelo criador não são executados. A validação de identidade antiga preserva rótulos de raça desconhecidos na biblioteca, mas é necessário selecionar uma raça reconhecida para iniciar uma nova campanha.

## Ficha de campanha (implementação parcial da etapa 05)

`character_sheet.tscn` e `character_sheet.gd` apresentam a campanha ativa em seis abas e solicitam a distribuição de pontos ao motor. As informações de combate, alquimia, características, equipamento e histórico representam os campos existentes. O histórico usa o registro geral limitado às últimas 100 mensagens, sem datas por evento. A apresentação não cria campos novos no save. A progressão já existente concede três pontos por nível e processa múltiplos níveis; valores não positivos de XP são recusados.

## Progressão inicial da etapa 05.1

`proficiency_system.gd` administra graus e limites; `learning_system.gd` avalia requisitos; `progression_system.gd` registra histórico estruturado. `progression.json` configura graus, catálogos e aptidões iniciais. A fachada `game.gd` valida comandos e integra combate, poções, alquimia e efeitos narrativos. `character_sheet.gd` apenas apresenta o estado e solicita comandos. O histórico individual não depende das 100 mensagens do log geral.

O estado de campanha recebe estruturas de progressão aditivas com marcador 1. Na leitura de saves anteriores sem o marcador, os campos são inicializados vazios em memória; nenhuma aptidão é concedida retroativamente e o arquivo não é alterado até um salvamento normal. A biblioteca permanece independente. A campanha salva inclui sua própria cópia de conteúdo; campanhas antigas conservam seu evento da mestra anterior e suas regras narrativas. O mecanismo de backup permanece inalterado.

O catálogo inicial contém uma habilidade aprendível, Chama Arcana. Os requisitos opcionais adicionais do avaliador incluem atributos, habilidades, conhecimentos, eventos e itens; ainda não há editor de catálogo ou duração temporária de características. Apenas os efeitos declarados suportados são executados. O treino é limitado diariamente, mas a economia e os limiares são provisórios. Em paisagem é necessário rolar a ficha para ver o conteúdo das abas.
