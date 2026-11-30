# Regras para Codex e colaboradores — Altaris

- Leia `docs/GDD.md`, `docs/ARCHITECTURE.md`, `docs/GAME_RULES.md` e `docs/ROADMAP.md` antes de alterações estruturais. O GDD Word original é a referência de design aprovada; exemplos numéricos são provisórios.
- Preserve Godot 4 Standard e GDScript; não introduza plugin externo ou backend obrigatório no modo solo sem aprovação.
- Separe regras do cliente visual. Nunca aplique dano, rolagem ou recompensa apenas na camada de UI. Conteúdos de campanhas são dados, não código executável.
- Não trate placeholders de multiplayer, IA, mestre ou animação como funcionais. O próximo marco é executar o smoke test e corrigir problemas reais antes de ampliar o escopo.
- Ao alterar conteúdo, rode `python tests/validate_content.py`; com Godot instalado, rode importação headless e smoke test conforme README. Acrescente testes para novos limites e regressões.
- Preserve a identidade de personagens separada do progresso de campanha e a compatibilidade dos saves; mudanças de formato exigem migração explícita.
- Não apague o salvamento do usuário durante testes. Prefira instâncias com persistência desativada.
- Trabalhe em incrementos pequenos, explique arquivos modificados, testes executados e limitações. Não invente resultados de testes.
