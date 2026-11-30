# Regras implementadas no protótipo 0.1

Parâmetros provisórios, não balanceados. Leia também o GDD integral.

| Sistema | Recorte implementado |
|---|---|
| Criação | Oito atributos base 5, +24 pontos, teto inicial 15; quatro classes iniciais. Cada raça concede uma proficiência e 25 XP nessa aptidão no início da campanha; gênero não modifica regras. O talento antigo é narrativo. Quatro características provisórias têm custo de criação e efeito de +5 ou −5 na vida máxima; até uma desvantagem concede um ponto. |
| Progressão | Próximo nível exige nível atual × 100 XP; +3 pontos por nível. Treino de atributo 1/dia, +1 atributo, +10 XP, 3 horas. Proficiências usam XP próprio, até 100 XP por dia por proficiência; um treino de proficiência por dia concede 25 XP e consome 3 horas. A mestra revela Chama Arcana; aprendê-la exige INT 12, nível 2, Magia elemental 100 XP, estar em Eldoria, 30 moedas e 4 horas. |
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

## Proficiências e origens

Os graus e modificadores configurados em `client/data/progression.json` são Iniciante (0 XP, +0), Aprendiz (100, +1), Competente (300, +2), Especialista (600, +3) e Mestre (1000, +4). Uma proficiência não aprendida é distinta de Iniciante. Ataques válidos concedem 10 XP à proficiência correspondente; curas efetivas e fabricação ou prática alquímica também concedem 10 XP. O limite de 100 XP por proficiência em cada dia se aplica às fontes de prática, treino e acontecimentos. Não há progresso por tempo ocioso.

Armas corpo a corpo, arcos e magia elemental aplicam o modificador ao acerto correspondente; Medicina acrescenta o modificador à cura por poção e Cura Vital. Alquimia a partir de Aprendiz reduz de duas para uma erva o custo da poção simples. Os valores são provisórios e não foram balanceados. As inscrições do santuário ensinam Alquimia e concedem 25 XP.

As classes começam com Corpo a corpo (Guerreiro), Magia elemental (Mago), Arcos (Arqueiro) ou Medicina (Curandeiro). As raças concedem 25 XP em Medicina (Humano), Magia elemental (Elfo) ou Corpo a corpo (Anão e Orc); quando coincide com a classe, soma-se à mesma proficiência. A mestra concede 25 XP de Magia elemental uma única vez ao revelar a técnica. Campanhas já salvas recebem estruturas vazias na memória, sem bônus retroativo. Uma nova campanha aplica as aptidões mesmo ao reutilizar uma identidade da biblioteca, sem modificar a identidade.

No resgate do prisioneiro, o sucesso concede a característica permanente Coragem do resgate, com +5 de vida máxima. Concessões repetidas são recusadas; sua remoção reverte o efeito. O histórico individual registra eventos, níveis, descobertas, aprendizado, mudanças de grau e características, independente do limite do log geral.
