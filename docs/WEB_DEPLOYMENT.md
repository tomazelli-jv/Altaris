# Altaris Web e PWA experimental

O preset `Web` usa Godot 4.7.2 Standard, GL Compatibility, Web sem threads e sem GDExtension. O preset inclui os JSONs de dados e exclui testes, retratos antigos e o próprio template de exportação. O template oficial sem threads para esta versão está em `client/web_templates/`; o instalador seletivo usa leitura parcial do arquivo oficial e verifica o CRC do ZIP. Ao atualizar o Godot, substitua o template pelo correspondente à nova versão e revise o preset.

## Gerar uma versão

No PowerShell, na raiz do projeto, forneça o caminho do **executável de console** do Godot 4.7.2:

```powershell
powershell -ExecutionPolicy Bypass -File tools/build-web.ps1 -Godot 'C:\caminho\Godot_v4.7.2-stable_win64_console.exe'
```

O script importa, exporta para um diretório temporário, verifica arquivos essenciais e cria `builds/web/` e `builds/Altaris_Web.zip`. Versões anteriores são renomeadas em `builds/` antes da substituição; arquivos de dados do jogador não são usados pelo processo. O script acrescenta `short_name`, cor do tema, idioma e `viewport-fit=contain`; também corrige o fallback offline para a URL terminada em `/`. Cada exportação gera uma versão nova do cache do service worker. Alterações diretamente em `index.html`, manifesto ou service worker gerados serão perdidas na próxima exportação; altere o script ou preset.

Sem o template, instale no Godot em **Editor → Manage Export Templates**, selecionando Web Single-Threaded, e ajuste o preset para usar o template instalado. Alternativamente, com Node e acesso à rede, `node tools/fetch-web-template.js` obtém apenas o template de release do pacote oficial 4.7.2, valida CRC e grava em `builds/web_nothreads_release.zip`; mova-o para `client/web_templates/`. Não substitua o template por um de versão diferente.

## Teste local sem Python

```powershell
node tools/serve-web.js
```

Abra `http://127.0.0.1:8080/`. O servidor é restrito a localhost e define tipos MIME e `no-store` para testes. Para testar em outro dispositivo é necessário HTTPS confiável; o endereço local HTTP de outro computador não fornece um contexto seguro. A verificação automatizada opcional em Chromium usa perfis novos em `builds/browser-test-*` e nunca acessa o perfil pessoal:

```powershell
node tools/check-web.js 'C:\Program Files\Google\Chrome\Application\chrome.exe'
```

O teste depende da geometria atual da tela e requer inspeção das imagens capturadas; não substitui teste de toque. `tools/check-web-reopen.js` aceita o caminho do mesmo perfil e, opcionalmente, `--apply-update` ou `--offline`. O teste offline pode registrar avisos esperados `ERR_INTERNET_DISCONNECTED` para pedidos de rede secundários.

## Publicar na Hostinger

1. No hPanel, crie um subdomínio dedicado e confira seu diretório público e certificado SSL. A estrutura exata depende do plano e da configuração da conta.
2. Faça backup dos arquivos já existentes nesse diretório. Envie `builds/Altaris_Web.zip` pelo gerenciador de arquivos e extraia o conteúdo **no diretório público do subdomínio**, sem criar uma pasta adicional.
3. Confirme que `index.html`, `index.js`, `index.wasm`, `index.pck`, `index.manifest.json`, `index.service.worker.js`, ícones e `.htaccess` estão juntos. O ZIP não contém os perfis de teste nem saves do computador.
4. Acesse `https://seu-subdominio/`. Verifique no navegador as respostas de `.wasm` (`application/wasm`), `.js` (`application/javascript`) e `.pck` (`application/octet-stream`). O `.htaccess` oferece esses tipos e solicita revalidação; confirme se a hospedagem o aplica. Não são necessários cabeçalhos de isolamento COOP/COEP para o preset sem threads.
5. Em novas versões, faça backup e substitua os arquivos do pacote no mesmo endereço. Mudar domínio, protocolo ou porta muda a origem de armazenamento e pode impedir o acesso aos dados anteriores. Com uma atualização pendente, a tela Configurações pode oferecer **Atualizar aplicativo**; aguarde o carregamento terminar antes de fechar a página.

No iPhone, abra o endereço HTTPS no Safari, use Compartilhar → Adicionar à Tela de Início e ative Abrir como App Web quando disponível. Veja as [instruções da Apple](https://support.apple.com/pt-br/guide/iphone/iphea86e5236/ios). Instalação, teclado virtual, áreas seguras, orientação, desempenho e persistência ainda precisam ser testados em aparelho real.

## Dados e limites

Na Web, `user://` usa IndexedDB do navegador, não os saves da instalação Windows; não há sincronização entre dispositivos. O navegador pode limitar ou remover dados. O jogo informa quando `OS.is_userfs_persistent()` reporta indisponibilidade, mas o próprio Godot alerta que essa verificação pode produzir falso positivo. Navegação privada, limpeza de dados e políticas do navegador podem impedir ou apagar os saves. Fechar o aplicativo imediatamente após salvar pode interromper sincronização assíncrona: aguarde alguns segundos.

A atualização e o offline foram exercitados localmente em Chrome desktop com perfil isolado, incluindo reabertura da campanha; não foram validados na Hostinger ou em Safari/iPhone. O funcionamento offline depende de uma visita online anterior, cache completo e política de armazenamento do navegador. No teste offline o Chrome registrou pedidos secundários com `ERR_INTERNET_DISCONNECTED`, embora o jogo e a campanha tenham carregado. O projeto não possui backend ou sincronização em nuvem. A [documentação do Godot](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_web.html) descreve as limitações do Web e a persistência.
