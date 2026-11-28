// =====================================================================
// CADASTRO PÚBLICO DE EMPRESA (pessoa jurídica) - paulo
//
// o trabalho pede que o solicitante possa ser pessoa fisica (cpf) OU empresa
// (cnpj, dados da empresa e responsavel legal). o back ja tinha a tabela de
// empresas (/empresas, do enzo), mas ela exige login, e quem ta se cadastrando
// ainda nao tem login. entao fiz essa rota publica so pro cadastro
//
// como funciona: numa transaçao so (ou grava tudo, ou nada):
//   1) cria a empresa (razao social, nome fantasia, cnpj, telefone, responsavel legal)
//   2) cria a conta de login do responsavel legal, ja ligada a essa empresa (company_id)
//      a conta sempre nasce como CLIENT (ninguem vira adm por aqui)
//
// rota: POST /cadastro-empresa (sem token)
// =====================================================================

const express = require("express");
const bcrypt = require("bcryptjs");
const { pool } = require("../config/db");
const { cpfValido, cnpjValido, limparEmail, soNumeros, problemaTelefone } = require("../utils/documentos");
const { responderErro } = require("../utils/banco");

const router = express.Router();

/**
 * @swagger
 * /cadastro-empresa:
 *   post:
 *     summary: Cadastro público de empresa (pessoa jurídica) com a conta do responsável legal
 *     description: Não precisa de login. Cria a empresa e a conta de acesso (perfil CLIENT) do responsável legal, ligada a ela, numa única transação.
 *     tags: [Empresas]
 *     security: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [corporate_name, cnpj, legal_rep_name, legal_rep_cpf, email, phone, password]
 *             properties:
 *               corporate_name: { type: string, example: TechNova Soluções LTDA }
 *               trade_name: { type: string, example: TechNova }
 *               cnpj: { type: string, example: '11.222.333/0001-81' }
 *               legal_rep_name: { type: string, example: Bruno Martins }
 *               legal_rep_cpf: { type: string, example: '529.982.247-25' }
 *               email: { type: string, example: bruno@technova.com.br }
 *               phone: { type: string, example: '(48) 98888-2222' }
 *               password: { type: string, example: '1234' }
 *     responses:
 *       201: { description: Empresa e conta criadas }
 *       400: { description: Dados inválidos (CNPJ, CPF, telefone, senha) }
 *       409: { description: CNPJ, e-mail ou CPF já cadastrado }
 */
router.post("/", async function (req, res) {
  // pega os campos do formulario e ja limpa (cnpj/cpf/telefone so com numeros, e-mail minusculo)
  const corporate_name = String(req.body.corporate_name || "").trim();
  const trade_name = String(req.body.trade_name || "").trim();
  const legal_rep_name = String(req.body.legal_rep_name || "").trim();
  const cnpj = soNumeros(req.body.cnpj || "");
  const legal_rep_cpf = soNumeros(req.body.legal_rep_cpf || "");
  const phone = soNumeros(req.body.phone || "");
  const email = limparEmail(req.body.email || "");
  const { password } = req.body;

  // confere tudo antes de ir pro banco, cada erro com uma mensagem clara
  if (!corporate_name || !legal_rep_name || !email) {
    return res.status(400).json({ erro: "Preencha a razão social, o nome do responsável e o e-mail." });
  }
  if (!cnpjValido(cnpj)) return res.status(400).json({ erro: "CNPJ inválido: confira os números." });
  if (!cpfValido(legal_rep_cpf)) return res.status(400).json({ erro: "CPF do responsável inválido: confira os números." });
  const problemaTel = problemaTelefone(phone);
  if (problemaTel) return res.status(400).json({ erro: problemaTel });
  if (typeof password !== "string" || password.length < 4) {
    return res.status(400).json({ erro: "A senha deve ter pelo menos 4 caracteres." });
  }

  // o "client" é uma conexao so pra essa transaçao
  const client = await pool.connect();
  try {
    // barra antes o que ja existe, pra dar uma mensagem certinha
    const cnpjRepetido = await client.query("SELECT 1 FROM companies WHERE cnpj = $1", [cnpj]);
    if (cnpjRepetido.rowCount) return res.status(409).json({ erro: "Já existe uma empresa cadastrada com esse CNPJ." });
    const usuarioRepetido = await client.query("SELECT lower(email) AS email FROM users WHERE lower(email) = $1 OR cpf = $2", [email, legal_rep_cpf]);
    if (usuarioRepetido.rowCount) {
      const ehEmail = usuarioRepetido.rows.some((u) => u.email === email);
      return res.status(409).json({ erro: ehEmail ? "Esse e-mail já está cadastrado." : "Esse CPF já está cadastrado." });
    }

    // a senha nunca vai pro banco do jeito que a pessoa digitou, so o hash dela
    const hash = await bcrypt.hash(password, 10);

    await client.query("BEGIN");
    // 1) a empresa (sem nome fantasia usa a razao social, igual na rota do enzo)
    const empresa = await client.query(
      `INSERT INTO companies (corporate_name, trade_name, cnpj, phone, legal_rep_name, legal_rep_cpf)
       VALUES ($1, $2, $3, $4, $5, $6) RETURNING id::int AS id, corporate_name, trade_name`,
      [corporate_name, trade_name || corporate_name, cnpj, phone, legal_rep_name, legal_rep_cpf],
    );
    // 2) a conta de login do responsavel, ja ligada a empresa
    const usuario = await client.query(
      `INSERT INTO users (name, email, password_hash, role, cpf, phone, company_id)
       VALUES ($1, $2, $3, 'CLIENT', $4, $5, $6) RETURNING id::int AS id, name, email, role`,
      [legal_rep_name, email, hash, legal_rep_cpf, phone, empresa.rows[0].id],
    );
    await client.query("COMMIT");

    res.status(201).json({ empresa: empresa.rows[0], usuario: usuario.rows[0] });
  } catch (err) {
    // se deu qualquer erro no meio, desfaz tudo (nao fica empresa sem conta)
    await client.query("ROLLBACK").catch(() => {});
    if (err.code === "23505") return res.status(409).json({ erro: "CNPJ, e-mail ou CPF já cadastrado." });
    responderErro(res, err);
  } finally {
    client.release();
  }
});

module.exports = router;
