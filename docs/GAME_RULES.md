# Regras implementadas no protótipo 0.1

Parâmetros provisórios, não balanceados. Leia também o GDD integral.

| Sistema | Recorte implementado |
|---|---|
| Criação | Oito atributos base 5, +24 pontos, teto inicial 15; quatro classes iniciais; raça e talento antigo narrativos. Quatro características provisórias têm custo de criação e efeito de +5 ou −5 na vida máxima; até uma desvantagem concede um ponto. |
| Progressão | Próximo nível exige nível atual × 100 XP; +3 pontos por nível. Treino 1/dia, +1 atributo, +10 XP, 3 horas. Mentor ensina fogo com INT 12, nível 2 e 30 moedas. |
| Testes | D20 + 2 × (piso(atributo/5) − 1), comparado à CD. Testes binários; críticos apenas nos ataques. Requisito CAR 15 para desconto garantido. |
| Combate | Iniciativa por AGI + D20; herói recebe PER adicional. 4 PA/turno (3 se descanso baixo ou carga elevada), recuperação de 6 energia; ataques, defesa, troca de fileira, cura, poção, estabilização e fuga. Companheiros e inimigos automáticos ao avançar seus turnos. |
| Alcance | Corpo a corpo exige frente e prioriza frente inimiga; armas de distância e fogo alcançam ambas. Ataque usa D20 + modificador contra CD 10, com dano dependente de arma/atributo e defesa reduzindo dano. |
| Morte | A 0 HP aliado fica incapacitado. 3 sucessos estabilizam, 3 falhas matam; aliados podem estabilizar; vitória/fuga estabiliza remanescentes. Derrota sem sobreviventes encerra possibilidade de recuperação naquela jornada. Descanso recupera estabilizados; elixir e ritual revivem mortos se existir sobrevivente. |
| Ressurreição | Receita encontrada nas ruínas. Elixir: INT 12, 3 práticas, 5 ervas, 3 cristais, 1 essência, 24h. Ritual: conhecimento, 1 essência, 2 cristais, 30 MP de conjurador apto, 6h. Valores ilustrativos. |
| Sobrevivência | Saciedade, hidratação, descanso diminuem com tempo; fome afeta dano, sede afeta precisão, descanso afeta PA. Moral é exibida, sem efeitos próprios ainda. Descanso de 8h restaura parte da vida e recursos. |
| Tempo | Relógio virtual por ações, viagem e combate. Eventos agendados ficam em fila e são exibidos quando a jornada está livre. A ameaça sobe a cada 5 dias até 3; altera preço e vida do vilão. |
| Inventário | Peso pessoal, capacidade 15 + 2×FOR, limite de viagem 125%; estoque compartilhado de 90 kg. Armas equipáveis, poções, rações, água e materiais. |
| Economia | Mercado em Eldoria, estoque limitado, preço-base com fator da ameaça e desconto fixo de 10%. Venda por metade do preço atual. |
| Alquimia | Prática e poções simples; elixir com receita e proficiência por sessões. Não há todas as profissões ainda. |
| Relacionamentos | Confiança de Helena/Adrian e reputação regional alteradas por escolhas. Não há simulação plena de facções, romance ou memória individual. |
| Editor | Cópia de campanha padrão, nome/descrição, localidades/rotas, eventos/escolhas/testes/requisitos, inimigos e encontros/recompensas. Efeitos avançados via JSON declarativo; não é necessário código executável. |

Combate, regras e conteúdo exigem teste em Godot. Ações definidas no GDD mas não presentes nesta tabela ainda não estão plenamente implementadas.
