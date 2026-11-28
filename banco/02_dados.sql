-- =====================================================================
-- SGEC - Gestão de Espaços  |  SCRIPT 2 de 2: DADOS DE EXEMPLO
--
-- rode DEPOIS do 01_estrutura.sql, no mesmo banco sgec
--   psql -U postgres -d sgec -f 02_dados.sql
--
-- coloca os dados que a gente usou pra testar: usuarios (adm, recepçao e clientes),
-- empresas, espaços com os horarios, equipamentos, reservas, check-ins e notificaçoes
-- as triggers ficam desligadas so durante os inserts (pra nao gerar notificaçao repetida)
-- e no final os contadores dos ids (sequences) sao ajustados
--
-- contas pra entrar no sistema (senha 1234 em todas):
--   ADM ............ gestao@sgec.edu.br
--   recepçao ....... funcionario@sgec.edu.br
--   cliente ........ cliente@sgec.edu.br
-- =====================================================================

-- Dumped from database version 18.3
-- Dumped by pg_dump version 18.3

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Data for Name: companies; Type: TABLE DATA; Schema: sgec; Owner: -
--

SET SESSION AUTHORIZATION DEFAULT;

ALTER TABLE sgec.companies DISABLE TRIGGER ALL;

INSERT INTO sgec.companies VALUES (1, 'TechNova Soluções em Software Ltda', 'TechNova', '12345678000195', '(48) 3333-1010', 'Bruno Martins', '11122233396', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.companies VALUES (2, 'BioLab Pesquisa e Inovação S.A.', 'BioLab', '98765432000198', '(48) 3333-2020', 'Carla Souza', '55566677720', '2026-10-18 15:36:14.587581-03');


ALTER TABLE sgec.companies ENABLE TRIGGER ALL;

--
-- Data for Name: spaces; Type: TABLE DATA; Schema: sgec; Owner: -
--

ALTER TABLE sgec.spaces DISABLE TRIGGER ALL;

INSERT INTO sgec.spaces VALUES (1, 'Estação Coworking A', 'COWORKING', 1, 'Mesa individual com monitor, tomada e rede cabeada.', 'Manter a mesa limpa ao sair.', 0, true, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.spaces VALUES (3, 'Laboratório de Eletrônica', 'LAB', 12, 'Bancadas com osciloscópios, fontes e kits de solda.', 'Uso obrigatório de pulseira antiestática. Manhã reservada para aulas.', 30, true, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.spaces VALUES (4, 'Laboratório de Química', 'LAB', 10, 'Bancadas, capela de exaustão e microscópios.', 'Uso obrigatório de jaleco, luvas e óculos de proteção.', 30, true, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.spaces VALUES (5, 'Estação Coworking B', 'COWORKING', 1, 'Em reforma.', NULL, 0, false, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.spaces VALUES (15, 'teste', 'LAB', 4, 'teste', 'arroz', 22, true, '2026-11-28 12:22:30.623157-03');
INSERT INTO sgec.spaces VALUES (2, 'Sala de Reunião Ipê', 'MEETING_ROOM', 8, 'Sala com TV 55", projetor e sistema de videoconferência.', 'Proibido consumir alimentos.', 15, true, '2026-10-18 15:36:14.587581-03');


ALTER TABLE sgec.spaces ENABLE TRIGGER ALL;

--
-- Data for Name: users; Type: TABLE DATA; Schema: sgec; Owner: -
--

ALTER TABLE sgec.users DISABLE TRIGGER ALL;

INSERT INTO sgec.users VALUES (2, 'Rafael Recepção', 'recepcao@sgec.edu.br', '$2b$10$hashficticio.recepcao..............', 'RECEPTION', NULL, '48999990002', NULL, true, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.users VALUES (3, 'Ana Lima', 'ana.lima@email.com', '$2b$10$hashficticio.ana...................', 'CLIENT', '12312312387', '48988881111', NULL, true, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.users VALUES (4, 'Bruno Martins', 'bruno@technova.com.br', '$2b$10$hashficticio.bruno.................', 'CLIENT', '11122233396', '48988882222', 1, true, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.users VALUES (5, 'Carla Souza', 'carla@biolab.com.br', '$2b$10$hashficticio.carla.................', 'CLIENT', '55566677720', '48988883333', 2, true, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.users VALUES (6, 'Diego Pesquisador', 'diego.pesquisa@univ.edu.br', '$2b$10$hashficticio.diego.................', 'CLIENT', '99988877714', '48988884444', NULL, true, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.users VALUES (10, 'Cliente Teste', 'cliente@sgec.edu.br', '$2b$10$uI2cDCMTVK6mcS9KKssQau6bLMAhKrjoEVf6frXTpfp.LpTwNw5n2', 'CLIENT', '39145672873', '48991234567', NULL, true, '2026-11-27 09:10:22.13894-03');
INSERT INTO sgec.users VALUES (11, 'Funcionário Teste', 'funcionario@sgec.edu.br', '$2b$10$UiHT.SzUAV0B55UJ6VaeP.T95P3y07aE5jf78RXE0sXrEKfL1aGBe', 'RECEPTION', '48261395782', '48997654321', NULL, true, '2026-11-27 09:10:22.270281-03');
INSERT INTO sgec.users VALUES (17, 'PAULO RICARDO', 'pr223071@gmail.com', '$2b$10$VhQwWuF6z8UYU6WbLbxyLuuDjEb4CrvPA5HD2cMHnrUsdltqTLjza', 'CLIENT', '29174187023', '55489960892', NULL, true, '2026-11-28 12:19:03.384909-03');
INSERT INTO sgec.users VALUES (1, 'Marina Gestora', 'gestao@sgec.edu.br', '$2b$10$U9P5tpXzPIDEsBeQf7wFf.5hTMdpUIG1R4J85.qwSHIayskP7B0Oi', 'ADMIN', NULL, '48999990001', NULL, true, '2026-10-18 15:36:14.587581-03');


ALTER TABLE sgec.users ENABLE TRIGGER ALL;

--
-- Data for Name: bookings; Type: TABLE DATA; Schema: sgec; Owner: -
--

ALTER TABLE sgec.bookings DISABLE TRIGGER ALL;

INSERT INTO sgec.bookings VALUES (56, 15, 17, '2026-11-28 12:26:00-03', '2026-11-28 13:00:00-03', 1, 'APPROVED', NULL, NULL, 1, '2026-11-28 12:25:20.982892-03', '2026-11-28 12:23:11.646746-03', '2026-11-28 12:25:20.982892-03');
INSERT INTO sgec.bookings VALUES (14, 2, 4, '2026-10-19 09:00:00-03', '2026-10-19 10:30:00-03', 6, 'PENDING', 'Kick-off do projeto. Precisa de projetor.', NULL, NULL, NULL, '2026-10-13 09:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (15, 3, 5, '2026-10-19 13:00:00-03', '2026-10-19 16:00:00-03', 10, 'PENDING', 'Workshop de sensores. Insumos: 2 osciloscópios e 4 kits de solda.', NULL, NULL, NULL, '2026-10-13 10:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (18, 2, 3, '2026-10-21 15:00:00-03', '2026-10-21 16:00:00-03', 2, 'PENDING', NULL, NULL, NULL, NULL, '2026-10-14 09:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (1, 1, 3, '2026-09-14 09:00:00-03', '2026-09-14 12:00:00-03', 1, 'APPROVED', NULL, NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-08 10:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (2, 1, 3, '2026-09-15 13:00:00-03', '2026-09-15 18:00:00-03', 1, 'APPROVED', NULL, NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-08 10:05:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (3, 2, 4, '2026-09-14 10:00:00-03', '2026-09-14 11:30:00-03', 6, 'APPROVED', 'Reunião de sprint com o cliente', NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-09 14:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (4, 2, 4, '2026-09-16 14:00:00-03', '2026-09-16 16:00:00-03', 5, 'APPROVED', 'Apresentação para investidores', NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-09 14:10:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (5, 3, 5, '2026-09-15 13:00:00-03', '2026-09-15 17:00:00-03', 8, 'APPROVED', 'Integrantes: Carla, Pedro, Júlia + 5 bolsistas', NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-10 09:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (7, 4, 5, '2026-09-17 08:00:00-03', '2026-09-17 12:00:00-03', 6, 'APPROVED', 'Análise de amostras - lote 14', NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-11 08:30:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (9, 3, 4, '2026-09-22 14:00:00-03', '2026-09-22 17:00:00-03', 4, 'APPROVED', 'Prototipação de placa IoT', NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-16 10:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (10, 4, 5, '2026-09-22 08:00:00-03', '2026-09-22 11:00:00-03', 4, 'APPROVED', 'Análise de amostras - lote 15', NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-16 11:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (11, 1, 6, '2026-09-23 08:00:00-03', '2026-09-23 12:00:00-03', 1, 'APPROVED', NULL, NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-17 09:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (12, 2, 4, '2026-09-23 10:00:00-03', '2026-09-23 12:00:00-03', 7, 'APPROVED', 'Planejamento trimestral', NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-17 09:30:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (13, 2, 3, '2026-09-23 14:00:00-03', '2026-09-23 15:00:00-03', 3, 'APPROVED', 'Entrevista com cliente', NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-18 15:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (16, 1, 3, '2026-10-20 08:00:00-03', '2026-10-20 12:00:00-03', 1, 'APPROVED', NULL, NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-10-13 11:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (6, 3, 6, '2026-09-17 13:00:00-03', '2026-09-17 15:00:00-03', 3, 'REJECTED', 'Teste de protótipo de drone', 'Uso de drones dentro do laboratório não é permitido pelo termo de uso.', 1, '2026-10-18 15:36:14.587581-03', '2026-09-10 11:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (8, 2, 6, '2026-09-21 09:00:00-03', '2026-09-21 10:00:00-03', 2, 'CANCELLED', 'Orientação de mestrado', NULL, 1, '2026-10-18 15:36:14.587581-03', '2026-09-15 16:00:00-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.bookings VALUES (17, 4, 6, '2026-10-20 08:00:00-03', '2026-10-20 10:00:00-03', 2, 'REJECTED', 'Preparo de reagentes', 'quantidade de pessoa muito baixa', 1, '2026-11-26 13:40:56.018703-03', '2026-10-14 08:00:00-03', '2026-11-26 13:40:56.018703-03');


ALTER TABLE sgec.bookings ENABLE TRIGGER ALL;

--
-- Data for Name: equipment; Type: TABLE DATA; Schema: sgec; Owner: -
--

ALTER TABLE sgec.equipment DISABLE TRIGGER ALL;

INSERT INTO sgec.equipment VALUES (1, 2, 'Projetor', 'Projetor Full HD', 1);
INSERT INTO sgec.equipment VALUES (2, 2, 'Kit videoconferência', 'Câmera 4K + microfone de mesa', 1);
INSERT INTO sgec.equipment VALUES (3, 3, 'Osciloscópio digital', '100 MHz, 4 canais', 4);
INSERT INTO sgec.equipment VALUES (4, 3, 'Kit de solda', 'Estação de solda + acessórios', 6);
INSERT INTO sgec.equipment VALUES (5, 3, 'Fonte de bancada', '0-30V / 0-5A', 6);
INSERT INTO sgec.equipment VALUES (6, 4, 'Microscópio óptico', 'Aumento até 1000x', 5);
INSERT INTO sgec.equipment VALUES (7, 4, 'Capela de exaustão', 'Capela para gases', 1);


ALTER TABLE sgec.equipment ENABLE TRIGGER ALL;

--
-- Data for Name: booking_equipment; Type: TABLE DATA; Schema: sgec; Owner: -
--

ALTER TABLE sgec.booking_equipment DISABLE TRIGGER ALL;

INSERT INTO sgec.booking_equipment VALUES (5, 3, 3);
INSERT INTO sgec.booking_equipment VALUES (15, 3, 2);
INSERT INTO sgec.booking_equipment VALUES (15, 4, 4);
INSERT INTO sgec.booking_equipment VALUES (7, 6, 3);
INSERT INTO sgec.booking_equipment VALUES (14, 1, 1);


ALTER TABLE sgec.booking_equipment ENABLE TRIGGER ALL;

--
-- Data for Name: booking_status_history; Type: TABLE DATA; Schema: sgec; Owner: -
--

ALTER TABLE sgec.booking_status_history DISABLE TRIGGER ALL;

INSERT INTO sgec.booking_status_history VALUES (1, 1, NULL, 'PENDING', 3, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (2, 2, NULL, 'PENDING', 3, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (3, 3, NULL, 'PENDING', 4, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (4, 4, NULL, 'PENDING', 4, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (5, 5, NULL, 'PENDING', 5, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (6, 6, NULL, 'PENDING', 6, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (7, 7, NULL, 'PENDING', 5, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (8, 8, NULL, 'PENDING', 6, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (9, 9, NULL, 'PENDING', 4, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (10, 10, NULL, 'PENDING', 5, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (11, 11, NULL, 'PENDING', 6, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (12, 12, NULL, 'PENDING', 4, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (13, 13, NULL, 'PENDING', 3, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (14, 14, NULL, 'PENDING', 4, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (15, 15, NULL, 'PENDING', 5, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (16, 16, NULL, 'PENDING', 3, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (17, 17, NULL, 'PENDING', 6, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (18, 18, NULL, 'PENDING', 3, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (19, 1, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (20, 2, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (21, 3, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (22, 4, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (23, 5, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (24, 7, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (25, 8, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (26, 9, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (27, 10, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (28, 11, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (29, 12, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (30, 13, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (31, 16, 'PENDING', 'APPROVED', 1, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (32, 6, 'PENDING', 'REJECTED', 1, 'Uso de drones dentro do laboratório não é permitido pelo termo de uso.', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (33, 8, 'APPROVED', 'CANCELLED', 6, NULL, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.booking_status_history VALUES (48, 17, 'PENDING', 'REJECTED', NULL, 'quantidade de pessoa muito baixa', '2026-11-26 13:40:56.018703-03');
INSERT INTO sgec.booking_status_history VALUES (80, 56, NULL, 'PENDING', 17, NULL, '2026-11-28 12:23:11.646746-03');
INSERT INTO sgec.booking_status_history VALUES (81, 56, 'PENDING', 'APPROVED', 1, NULL, '2026-11-28 12:25:20.982892-03');


ALTER TABLE sgec.booking_status_history ENABLE TRIGGER ALL;

--
-- Data for Name: checkins; Type: TABLE DATA; Schema: sgec; Owner: -
--

ALTER TABLE sgec.checkins DISABLE TRIGGER ALL;

INSERT INTO sgec.checkins VALUES (7, 8, '36c74fdd-8e93-4508-bf35-8f90e00b2108', '2026-09-21 10:00:00-03', NULL, NULL, NULL);
INSERT INTO sgec.checkins VALUES (13, 16, 'cbc7d778-dd94-46a0-8699-0118fc33eeaa', '2026-10-20 12:00:00-03', NULL, NULL, NULL);
INSERT INTO sgec.checkins VALUES (1, 1, '62b9aa1e-85a2-474f-be94-9ca498cbf313', '2026-09-14 12:00:00-03', '2026-09-14 09:05:00-03', '2026-09-14 11:50:00-03', 2);
INSERT INTO sgec.checkins VALUES (2, 2, '97a0a3f3-3623-492f-8a9c-fdd4ca55430b', '2026-09-15 18:00:00-03', '2026-09-15 13:05:00-03', '2026-09-15 17:50:00-03', 2);
INSERT INTO sgec.checkins VALUES (3, 3, 'f991050c-6cc4-46b2-9a39-6ceb67a3e35f', '2026-09-14 11:30:00-03', '2026-09-14 10:05:00-03', '2026-09-14 11:20:00-03', 2);
INSERT INTO sgec.checkins VALUES (4, 4, 'e46d7040-7909-439e-b814-104ec6d4072e', '2026-09-16 16:00:00-03', '2026-09-16 14:05:00-03', '2026-09-16 15:50:00-03', 2);
INSERT INTO sgec.checkins VALUES (5, 5, 'a0969bc1-e46a-4916-9096-bd3199604d94', '2026-09-15 17:00:00-03', '2026-09-15 13:05:00-03', '2026-09-15 16:50:00-03', 2);
INSERT INTO sgec.checkins VALUES (6, 7, '2bcad3ff-524c-42ad-9d36-b40b46fd6795', '2026-09-17 12:00:00-03', '2026-09-17 08:05:00-03', '2026-09-17 11:50:00-03', 2);
INSERT INTO sgec.checkins VALUES (8, 9, '2d88ca81-9a1f-4d90-838b-00db5ca07a19', '2026-09-22 17:00:00-03', '2026-09-22 14:05:00-03', '2026-09-22 16:50:00-03', 2);
INSERT INTO sgec.checkins VALUES (9, 10, '036dd5ed-e5ac-4664-8076-2d8398d29cd3', '2026-09-22 11:00:00-03', '2026-09-22 08:05:00-03', '2026-09-22 10:50:00-03', 2);
INSERT INTO sgec.checkins VALUES (10, 11, '322572fa-af9e-49f6-9f8d-cc58f8ea937a', '2026-09-23 12:00:00-03', '2026-09-23 08:05:00-03', '2026-09-23 11:50:00-03', 2);
INSERT INTO sgec.checkins VALUES (11, 12, '47d1bb41-0a92-4b11-b474-918afd672872', '2026-09-23 12:00:00-03', '2026-09-23 10:05:00-03', '2026-09-23 11:50:00-03', 2);
INSERT INTO sgec.checkins VALUES (12, 13, 'b3926055-67db-4b14-91bd-d8963de3e3a9', '2026-09-23 15:00:00-03', '2026-09-23 14:05:00-03', '2026-09-23 14:50:00-03', 2);
INSERT INTO sgec.checkins VALUES (26, 56, '98d4048a-d343-4b91-96b6-e3941ef0fc56', '2026-11-28 13:00:00-03', '2026-11-28 12:27:13.514712-03', NULL, 1);


ALTER TABLE sgec.checkins ENABLE TRIGGER ALL;

--
-- Data for Name: notifications; Type: TABLE DATA; Schema: sgec; Owner: -
--

ALTER TABLE sgec.notifications DISABLE TRIGGER ALL;

INSERT INTO sgec.notifications VALUES (81, 17, 56, 'EMAIL', 'Reserva #56 APROVADA', 'Sua reserva do espaço "teste" em 28/11/2026 12:26 foi APROVADA.', '2026-11-28 12:25:20.982892-03', '2026-11-28 13:03:03.153547-03');
INSERT INTO sgec.notifications VALUES (1, 3, 1, 'EMAIL', 'Reserva #1 recebida e está aguardando análise', 'Sua reserva do espaço "Estação Coworking A" em 14/09/2026 09:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (2, 3, 2, 'EMAIL', 'Reserva #2 recebida e está aguardando análise', 'Sua reserva do espaço "Estação Coworking A" em 15/09/2026 13:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (3, 4, 3, 'EMAIL', 'Reserva #3 recebida e está aguardando análise', 'Sua reserva do espaço "Sala de Reunião Ipê" em 14/09/2026 10:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (4, 4, 4, 'EMAIL', 'Reserva #4 recebida e está aguardando análise', 'Sua reserva do espaço "Sala de Reunião Ipê" em 16/09/2026 14:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (5, 5, 5, 'EMAIL', 'Reserva #5 recebida e está aguardando análise', 'Sua reserva do espaço "Laboratório de Eletrônica" em 15/09/2026 13:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (19, 3, 1, 'EMAIL', 'Reserva #1 APROVADA', 'Sua reserva do espaço "Estação Coworking A" em 14/09/2026 09:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (14, 4, 14, 'EMAIL', 'Reserva #14 recebida e está aguardando análise', 'Sua reserva do espaço "Sala de Reunião Ipê" em 19/10/2026 09:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-11-28 11:37:05.548221-03');
INSERT INTO sgec.notifications VALUES (15, 5, 15, 'EMAIL', 'Reserva #15 recebida e está aguardando análise', 'Sua reserva do espaço "Laboratório de Eletrônica" em 19/10/2026 13:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-11-28 11:37:05.561035-03');
INSERT INTO sgec.notifications VALUES (16, 3, 16, 'EMAIL', 'Reserva #16 recebida e está aguardando análise', 'Sua reserva do espaço "Estação Coworking A" em 20/10/2026 08:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-11-28 11:37:05.567349-03');
INSERT INTO sgec.notifications VALUES (17, 6, 17, 'EMAIL', 'Reserva #17 recebida e está aguardando análise', 'Sua reserva do espaço "Laboratório de Química" em 20/10/2026 08:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-11-28 11:37:05.57099-03');
INSERT INTO sgec.notifications VALUES (18, 3, 18, 'EMAIL', 'Reserva #18 recebida e está aguardando análise', 'Sua reserva do espaço "Sala de Reunião Ipê" em 21/10/2026 15:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-11-28 11:37:05.575975-03');
INSERT INTO sgec.notifications VALUES (31, 3, 16, 'EMAIL', 'Reserva #16 APROVADA', 'Sua reserva do espaço "Estação Coworking A" em 20/10/2026 08:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-11-28 11:37:05.610377-03');
INSERT INTO sgec.notifications VALUES (6, 6, 6, 'EMAIL', 'Reserva #6 recebida e está aguardando análise', 'Sua reserva do espaço "Laboratório de Eletrônica" em 17/09/2026 13:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (7, 5, 7, 'EMAIL', 'Reserva #7 recebida e está aguardando análise', 'Sua reserva do espaço "Laboratório de Química" em 17/09/2026 08:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (8, 6, 8, 'EMAIL', 'Reserva #8 recebida e está aguardando análise', 'Sua reserva do espaço "Sala de Reunião Ipê" em 21/09/2026 09:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (9, 4, 9, 'EMAIL', 'Reserva #9 recebida e está aguardando análise', 'Sua reserva do espaço "Laboratório de Eletrônica" em 22/09/2026 14:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (10, 5, 10, 'EMAIL', 'Reserva #10 recebida e está aguardando análise', 'Sua reserva do espaço "Laboratório de Química" em 22/09/2026 08:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (11, 6, 11, 'EMAIL', 'Reserva #11 recebida e está aguardando análise', 'Sua reserva do espaço "Estação Coworking A" em 23/09/2026 08:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (12, 4, 12, 'EMAIL', 'Reserva #12 recebida e está aguardando análise', 'Sua reserva do espaço "Sala de Reunião Ipê" em 23/09/2026 10:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (13, 3, 13, 'EMAIL', 'Reserva #13 recebida e está aguardando análise', 'Sua reserva do espaço "Sala de Reunião Ipê" em 23/09/2026 14:00 foi recebida e está aguardando análise.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (20, 3, 2, 'EMAIL', 'Reserva #2 APROVADA', 'Sua reserva do espaço "Estação Coworking A" em 15/09/2026 13:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (21, 4, 3, 'EMAIL', 'Reserva #3 APROVADA', 'Sua reserva do espaço "Sala de Reunião Ipê" em 14/09/2026 10:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (22, 4, 4, 'EMAIL', 'Reserva #4 APROVADA', 'Sua reserva do espaço "Sala de Reunião Ipê" em 16/09/2026 14:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (23, 5, 5, 'EMAIL', 'Reserva #5 APROVADA', 'Sua reserva do espaço "Laboratório de Eletrônica" em 15/09/2026 13:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (24, 5, 7, 'EMAIL', 'Reserva #7 APROVADA', 'Sua reserva do espaço "Laboratório de Química" em 17/09/2026 08:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (25, 6, 8, 'EMAIL', 'Reserva #8 APROVADA', 'Sua reserva do espaço "Sala de Reunião Ipê" em 21/09/2026 09:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (26, 4, 9, 'EMAIL', 'Reserva #9 APROVADA', 'Sua reserva do espaço "Laboratório de Eletrônica" em 22/09/2026 14:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (27, 5, 10, 'EMAIL', 'Reserva #10 APROVADA', 'Sua reserva do espaço "Laboratório de Química" em 22/09/2026 08:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (28, 6, 11, 'EMAIL', 'Reserva #11 APROVADA', 'Sua reserva do espaço "Estação Coworking A" em 23/09/2026 08:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (29, 4, 12, 'EMAIL', 'Reserva #12 APROVADA', 'Sua reserva do espaço "Sala de Reunião Ipê" em 23/09/2026 10:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (30, 3, 13, 'EMAIL', 'Reserva #13 APROVADA', 'Sua reserva do espaço "Sala de Reunião Ipê" em 23/09/2026 14:00 foi APROVADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (32, 6, 6, 'EMAIL', 'Reserva #6 RECUSADA', 'Sua reserva do espaço "Laboratório de Eletrônica" em 17/09/2026 13:00 foi RECUSADA. Motivo: Uso de drones dentro do laboratório não é permitido pelo termo de uso.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (33, 6, 8, 'EMAIL', 'Reserva #8 CANCELADA', 'Sua reserva do espaço "Sala de Reunião Ipê" em 21/09/2026 09:00 foi CANCELADA.', '2026-10-18 15:36:14.587581-03', '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.notifications VALUES (80, 17, 56, 'EMAIL', 'Reserva #56 recebida e está aguardando análise', 'Sua reserva do espaço "teste" em 28/11/2026 12:26 foi recebida e está aguardando análise.', '2026-11-28 12:23:11.646746-03', '2026-11-28 12:23:28.388088-03');
INSERT INTO sgec.notifications VALUES (48, 6, 17, 'EMAIL', 'Reserva #17 RECUSADA', 'Sua reserva do espaço "Laboratório de Química" em 20/10/2026 08:00 foi RECUSADA. Motivo: quantidade de pessoa muito baixa', '2026-11-26 13:40:56.018703-03', '2026-11-28 11:37:05.614197-03');


ALTER TABLE sgec.notifications ENABLE TRIGGER ALL;

--
-- Data for Name: space_availability; Type: TABLE DATA; Schema: sgec; Owner: -
--

ALTER TABLE sgec.space_availability DISABLE TRIGGER ALL;

INSERT INTO sgec.space_availability VALUES (1, 1, 1, '08:00:00', '20:00:00', true);
INSERT INTO sgec.space_availability VALUES (2, 1, 2, '08:00:00', '20:00:00', true);
INSERT INTO sgec.space_availability VALUES (3, 1, 3, '08:00:00', '20:00:00', true);
INSERT INTO sgec.space_availability VALUES (4, 1, 4, '08:00:00', '20:00:00', true);
INSERT INTO sgec.space_availability VALUES (5, 1, 5, '08:00:00', '20:00:00', true);
INSERT INTO sgec.space_availability VALUES (6, 1, 6, '08:00:00', '12:00:00', true);
INSERT INTO sgec.space_availability VALUES (7, 2, 1, '08:00:00', '18:00:00', true);
INSERT INTO sgec.space_availability VALUES (8, 2, 2, '08:00:00', '18:00:00', true);
INSERT INTO sgec.space_availability VALUES (9, 2, 3, '08:00:00', '18:00:00', true);
INSERT INTO sgec.space_availability VALUES (10, 2, 4, '08:00:00', '18:00:00', true);
INSERT INTO sgec.space_availability VALUES (11, 2, 5, '08:00:00', '18:00:00', true);
INSERT INTO sgec.space_availability VALUES (12, 3, 1, '08:00:00', '12:00:00', false);
INSERT INTO sgec.space_availability VALUES (13, 3, 2, '08:00:00', '12:00:00', false);
INSERT INTO sgec.space_availability VALUES (14, 3, 3, '08:00:00', '12:00:00', false);
INSERT INTO sgec.space_availability VALUES (15, 3, 4, '08:00:00', '12:00:00', false);
INSERT INTO sgec.space_availability VALUES (16, 3, 5, '08:00:00', '12:00:00', false);
INSERT INTO sgec.space_availability VALUES (17, 3, 1, '13:00:00', '17:00:00', true);
INSERT INTO sgec.space_availability VALUES (18, 3, 2, '13:00:00', '17:00:00', true);
INSERT INTO sgec.space_availability VALUES (19, 3, 3, '13:00:00', '17:00:00', true);
INSERT INTO sgec.space_availability VALUES (20, 3, 4, '13:00:00', '17:00:00', true);
INSERT INTO sgec.space_availability VALUES (21, 3, 5, '13:00:00', '17:00:00', true);
INSERT INTO sgec.space_availability VALUES (22, 4, 2, '08:00:00', '12:00:00', true);
INSERT INTO sgec.space_availability VALUES (23, 4, 4, '08:00:00', '12:00:00', true);
INSERT INTO sgec.space_availability VALUES (33, 15, 1, '08:00:00', '18:00:00', true);
INSERT INTO sgec.space_availability VALUES (34, 15, 2, '08:00:00', '18:00:00', true);
INSERT INTO sgec.space_availability VALUES (35, 15, 3, '08:00:00', '18:00:00', true);
INSERT INTO sgec.space_availability VALUES (36, 15, 4, '08:00:00', '18:00:00', true);
INSERT INTO sgec.space_availability VALUES (37, 15, 5, '08:00:00', '18:00:00', true);
INSERT INTO sgec.space_availability VALUES (38, 15, 6, '00:00:00', '23:00:00', true);


ALTER TABLE sgec.space_availability ENABLE TRIGGER ALL;

--
-- Data for Name: space_blocks; Type: TABLE DATA; Schema: sgec; Owner: -
--

ALTER TABLE sgec.space_blocks DISABLE TRIGGER ALL;

INSERT INTO sgec.space_blocks VALUES (1, 3, '2026-10-23 08:00:00-03', '2026-10-23 18:00:00-03', 'Manutenção preventiva das bancadas', 1, '2026-10-18 15:36:14.587581-03');
INSERT INTO sgec.space_blocks VALUES (2, 2, '2026-10-30 08:00:00-03', '2026-10-30 18:00:00-03', 'Evento interno: Semana Acadêmica', 1, '2026-10-18 15:36:14.587581-03');


ALTER TABLE sgec.space_blocks ENABLE TRIGGER ALL;

--
-- Name: booking_status_history_id_seq; Type: SEQUENCE SET; Schema: sgec; Owner: -
--

SELECT pg_catalog.setval('sgec.booking_status_history_id_seq', 90, true);


--
-- Name: bookings_id_seq; Type: SEQUENCE SET; Schema: sgec; Owner: -
--

SELECT pg_catalog.setval('sgec.bookings_id_seq', 67, true);


--
-- Name: checkins_id_seq; Type: SEQUENCE SET; Schema: sgec; Owner: -
--

SELECT pg_catalog.setval('sgec.checkins_id_seq', 28, true);


--
-- Name: companies_id_seq; Type: SEQUENCE SET; Schema: sgec; Owner: -
--

SELECT pg_catalog.setval('sgec.companies_id_seq', 5, true);


--
-- Name: equipment_id_seq; Type: SEQUENCE SET; Schema: sgec; Owner: -
--

SELECT pg_catalog.setval('sgec.equipment_id_seq', 16, true);


--
-- Name: notifications_id_seq; Type: SEQUENCE SET; Schema: sgec; Owner: -
--

SELECT pg_catalog.setval('sgec.notifications_id_seq', 90, true);


--
-- Name: space_availability_id_seq; Type: SEQUENCE SET; Schema: sgec; Owner: -
--

SELECT pg_catalog.setval('sgec.space_availability_id_seq', 40, true);


--
-- Name: space_blocks_id_seq; Type: SEQUENCE SET; Schema: sgec; Owner: -
--

SELECT pg_catalog.setval('sgec.space_blocks_id_seq', 5, true);


--
-- Name: spaces_id_seq; Type: SEQUENCE SET; Schema: sgec; Owner: -
--

SELECT pg_catalog.setval('sgec.spaces_id_seq', 16, true);


--
-- Name: users_id_seq; Type: SEQUENCE SET; Schema: sgec; Owner: -
--

SELECT pg_catalog.setval('sgec.users_id_seq', 19, true);


