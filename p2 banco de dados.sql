CREATE DATABASE IF NOT EXISTS techmarica;
USE techmarica;

CREATE TABLE produtos (
  id INT AUTO_INCREMENT PRIMARY KEY,
  codigo VARCHAR(20) NOT NULL UNIQUE,
  nome VARCHAR(100) NOT NULL,
  responsavel_tecnico VARCHAR(100) NOT NULL,
  custo_producao DECIMAL(10,2) NOT NULL,
  data_criacao DATE NOT NULL
);

CREATE TABLE funcionarios (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(100) NOT NULL,
  area VARCHAR(50) NOT NULL,
  email VARCHAR(120) NOT NULL UNIQUE,
  ativo BOOLEAN NOT NULL DEFAULT TRUE,
  data_contratacao DATE NOT NULL
);

CREATE TABLE maquinas (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(80) NOT NULL,
  localizacao VARCHAR(100),
  status VARCHAR(20) NOT NULL DEFAULT 'ATIVA'
);

CREATE TABLE ordens_producao (
  id INT AUTO_INCREMENT PRIMARY KEY,
  produto_id INT NOT NULL,
  maquina_id INT NOT NULL,
  autorizado_por INT NOT NULL,
  data_inicio DATETIME NOT NULL,
  data_conclusao DATETIME NULL,
  status VARCHAR(30) NOT NULL DEFAULT 'EM PRODUÇÃO',
  quantidade INT NOT NULL DEFAULT 1,
  observacoes TEXT,
  FOREIGN KEY (produto_id) REFERENCES produtos(id) ON DELETE RESTRICT ON UPDATE CASCADE,
  FOREIGN KEY (maquina_id) REFERENCES maquinas(id) ON DELETE RESTRICT ON UPDATE CASCADE,
  FOREIGN KEY (autorizado_por) REFERENCES funcionarios(id) ON DELETE RESTRICT ON UPDATE CASCADE
);

INSERT INTO produtos (codigo, nome, responsavel_tecnico, custo_producao, data_criacao) VALUES
('P001','Sensor de Temperatura X1','Dr. Ana Silva', 12.50, '2023-03-01'),
('P002','Placa Controladora A2','Eng. Carlos Pereira', 45.00, '2022-08-15'),
('P003','Modulo WiFi M3','Eng. Carlos Pereira', 28.90, '2024-01-10'),
('P004','Sensor de Pressão Z5','Dr. Ana Silva', 15.75, '2021-11-20'),
('P005','Módulo Inteligente I9','Eng. Mariana Costa', 78.20, '2020-06-05');

INSERT INTO funcionarios (nome, area, email, ativo, data_contratacao) VALUES
('Marcos Oliveira','Produção','marcos.oliveira@techmarica.com', TRUE, '2021-02-10'),
('Luciana Freitas','Qualidade','luciana.freitas@techmarica.com', TRUE, '2020-07-01'),
('Rafael Gomes','Manutenção','rafael.gomes@techmarica.com', TRUE, '2019-09-23'),
('Beatriz Castro','Produção','beatriz.castro@techmarica.com', FALSE, '2018-05-15'),
('Felipe Rocha','Planejamento','felipe.rocha@techmarica.com', TRUE, '2022-12-01');

INSERT INTO maquinas (nome, localizacao, status) VALUES
('Linha 1 - SMT','Galpão A','ATIVA'),
('Linha 2 - Montagem','Galpão B','ATIVA'),
('Prensa de Testes','Galpão C','MANUTENCAO');

INSERT INTO ordens_producao (produto_id, maquina_id, autorizado_por, data_inicio, data_conclusao, status, quantidade, observacoes) VALUES
(1, 1, 1, '2024-10-01 08:00:00', '2024-10-01 16:00:00', 'FINALIZADA', 100, 'Produção piloto'),
(2, 2, 5, '2024-11-05 07:30:00', NULL, 'EM PRODUÇÃO', 50, 'Lote regular'),
(3, 1, 2, '2024-11-10 09:00:00', NULL, 'EM PRODUÇÃO', 200, 'Produção para cliente X'),
(4, 2, 1, '2024-09-12 08:00:00', '2024-09-12 12:00:00', 'FINALIZADA', 80, 'Teste de calibração'),
(5, 1, 3, '2024-11-18 14:00:00', NULL, 'EM PRODUÇÃO', 20, 'Amostras');


-- listagem completa das ordens de produção com detalhes (produto, máquina, funcionário e datas)
SELECT
  op.id AS ordem_id,
  p.codigo AS produto_codigo,
  p.nome AS produto_nome,
  m.nome AS maquina,
  f.nome AS autorizado_por,
  op.data_inicio,
  op.data_conclusao,
  op.status,
  op.quantidade,
  op.observacoes
FROM ordens_producao op
JOIN produtos p ON op.produto_id = p.id
JOIN maquinas m ON op.maquina_id = m.id
JOIN funcionarios f ON op.autorizado_por = f.id
ORDER BY op.data_inicio DESC;

-- filtragem de funcionários inativos
SELECT * FROM funcionarios WHERE ativo = FALSE;


-- contagem total de produtos por responsável técnico
SELECT responsavel_tecnico, COUNT(*) AS total_produtos
FROM produtos
GROUP BY responsavel_tecnico;


-- seleção de produtos cujo nome começa com a letra 'S' (exemplo)
SELECT id, codigo, nome FROM produtos
WHERE nome LIKE 'S%';

-- cálculo automático da "idade" do produto (em anos) desde data_criacao
SELECT
  id, codigo, nome, data_criacao,
  TIMESTAMPDIFF(YEAR, data_criacao, CURDATE()) AS idade_anos
FROM produtos;

-- ordens finalizadas nos últimos 90 dias (exemplo de funções de data e filtragem)
SELECT op.id, p.nome, op.data_inicio, op.data_conclusao, op.status
FROM ordens_producao op
JOIN produtos p ON op.produto_id = p.id
WHERE op.status = 'FINALIZADA' AND op.data_conclusao >= DATE_SUB(CURDATE(), INTERVAL 90 DAY);

SELECT op.id, p.nome AS produto, COALESCE(f.nome,'-') AS autorizado_por, op.status
FROM ordens_producao op
LEFT JOIN funcionarios f ON op.autorizado_por = f.id
JOIN produtos p ON op.produto_id = p.id;

SELECT id, codigo, nome, custo_producao
FROM produtos;


-- VIEW
CREATE OR REPLACE VIEW vw_resumo_producao AS
SELECT
  op.id AS ordem_id,
  p.codigo AS produto_codigo,
  p.nome AS produto_nome,
  p.responsavel_tecnico,
  m.nome AS maquina,
  f.nome AS autorizado_por,
  op.data_inicio,
  op.data_conclusao,
  op.status,
  op.quantidade
FROM ordens_producao op
JOIN produtos p ON op.produto_id = p.id
JOIN maquinas m ON op.maquina_id = m.id
JOIN funcionarios f ON op.autorizado_por = f.id;

SELECT * FROM vw_resumo_producao ORDER BY data_inicio DESC;

-- STORED PROCEDURE
DELIMITER $$
CREATE PROCEDURE sp_criar_ordem (
  IN p_produto_id INT,
  IN p_autorizado_por INT,
  IN p_maquina_id INT,
  IN p_quantidade INT
)
BEGIN
  INSERT INTO ordens_producao (produto_id, maquina_id, autorizado_por, data_inicio, status, quantidade)
  VALUES (p_produto_id, p_maquina_id, p_autorizado_por, NOW(), 'EM PRODUÇÃO', p_quantidade);

  SELECT CONCAT('Ordem criada com sucesso. ID = ', LAST_INSERT_ID()) AS mensagem;
END$$
DELIMITER ;

-- TRIGGER
DELIMITER $$
CREATE TRIGGER trg_ordem_conclusa BEFORE UPDATE ON ordens_producao
FOR EACH ROW
BEGIN
  -- se antes era NULL e agora não é NULL, marcar como finalizada
  IF OLD.data_conclusao IS NULL AND NEW.data_conclusao IS NOT NULL THEN
    SET NEW.status = 'FINALIZADA';
  END IF;
END$$
DELIMITER ;

UPDATE produtos SET custo_producao = 13.00 WHERE codigo = 'P001';

UPDATE funcionarios SET ativo = FALSE WHERE email = 'felipe.rocha@techmarica.com';

CREATE INDEX idx_ordens_data_inicio ON ordens_producao(data_inicio);





