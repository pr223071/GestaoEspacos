import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { Eye, EyeOff } from 'lucide-react';
import { mascaraCpf, mascaraCnpj, mascaraTelefone, soNumeros, cpfValido } from '../utils/mascaras';

// endereço do backend; se um dia mudar a porta, muda só aqui
const API_URL = 'http://localhost:3080';

// paulo: o formulario agora tem 2 tipos, como o trabalho pede (solicitante pessoa fisica ou empresa)
//   'pf'      -> pessoa fisica: nome, cpf... (vai pro POST /clients, igual antes)
//   'empresa' -> pessoa juridica: dados da empresa + responsavel legal (vai pro POST /cadastro-empresa)
//                a conta de login fica no nome do responsavel, ligada a empresa
const VAZIO = {
  name: '',
  email: '',
  cpf: '',
  phone: '',
  password: '',
  confirmar: '',
  // so da empresa
  corporate_name: '',
  trade_name: '',
  cnpj: '',
};

// formulário de cadastro (tema branco). Ele fica dentro da tela Auth (pages/auth.jsx).
// onCadastrado: avisa a tela Auth qual e-mail foi criado, para o login já abrir preenchido
function Signup({ onCadastrado }) {
  // um objeto só com todos os campos do formulário
  const [form, setForm] = useState(VAZIO);
  const [tipo, setTipo] = useState('pf'); // paulo: 'pf' ou 'empresa'
  const [erro, setErro] = useState('');
  const [carregando, setCarregando] = useState(false);
  const [mostrarSenha, setMostrarSenha] = useState(false);

  const navigate = useNavigate();
  const empresa = tipo === 'empresa';

  // atualiza só o campo que mudou (usa o "name" do input)
  // cpf, cnpj e telefone já ganham a máscara enquanto digita
  function alterar(e) {
    const { name, value } = e.target;
    let valor = value;
    if (name === 'cpf') valor = mascaraCpf(value);
    if (name === 'cnpj') valor = mascaraCnpj(value);
    if (name === 'phone') valor = mascaraTelefone(value);
    setForm({ ...form, [name]: valor });
  }

  // paulo: troca entre pessoa fisica e empresa e limpa o erro
  function trocarTipo(novo) {
    setTipo(novo);
    setErro('');
  }

  async function handleSubmit(e) {
    e.preventDefault();
    setErro('');

    // paulo: confere os digitos do cpf aqui tambem, pra avisar antes de mandar pro back
    if (!cpfValido(form.cpf)) {
      setErro(empresa ? 'CPF do responsável inválido: confira os números' : 'CPF inválido: confira os números');
      return;
    }
    if (empresa && soNumeros(form.cnpj).length !== 14) {
      setErro('CNPJ inválido: deve ter 14 números');
      return;
    }
    const tel = soNumeros(form.phone);
    if (tel.length !== 10 && tel.length !== 11) {
      setErro('Telefone inválido: informe o DDD + número');
      return;
    }
    // paulo: minimo de 4 caracteres, igual no back e na tela de usuarios
    if (form.password.length < 4) {
      setErro('A senha deve ter pelo menos 4 caracteres');
      return;
    }
    if (form.password !== form.confirmar) {
      setErro('As senhas não conferem');
      return;
    }

    setCarregando(true);
    try {
      // paulo: cada tipo vai pra sua rota
      // pessoa fisica: mesma rota de criação de cliente; sem token o backend força role CLIENT
      // empresa: rota nova que cria a empresa e a conta do responsavel juntas
      const response = empresa
        ? await fetch(`${API_URL}/cadastro-empresa`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
              corporate_name: form.corporate_name,
              trade_name: form.trade_name,
              cnpj: soNumeros(form.cnpj),
              legal_rep_name: form.name,
              legal_rep_cpf: soNumeros(form.cpf),
              email: form.email,
              phone: soNumeros(form.phone),
              password: form.password,
            }),
          })
        : await fetch(`${API_URL}/clients`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
              name: form.name,
              email: form.email,
              // no banco cpf e telefone ficam só com números
              cpf: soNumeros(form.cpf),
              phone: soNumeros(form.phone),
              password: form.password,
              role: 'CLIENT',
            }),
          });

      const dados = await response.json();

      if (!response.ok) {
        setErro(dados.erro || dados.error || 'Não foi possível criar a conta');
        return;
      }

      // conta criada: limpa o form e desliza para o login com o e-mail preenchido
      onCadastrado(form.email);
      setForm(VAZIO);
      navigate('/login');
    } catch {
      setErro('Não foi possível conectar ao servidor');
    } finally {
      setCarregando(false);
    }
  }

  return (
    <form className="auth-form" onSubmit={handleSubmit}>
      <div className="auth-meio">
        <h1 className={empresa ? 'auth-titulo compacto' : 'auth-titulo'}>Cadastro</h1>

        {/* paulo: botoes pra escolher pessoa fisica ou empresa */}
        <div className="auth-tipo" role="group" aria-label="Tipo de cadastro">
          <button type="button" className={!empresa ? 'ativo' : ''} onClick={() => trocarTipo('pf')}>
            Pessoa física
          </button>
          <button type="button" className={empresa ? 'ativo' : ''} onClick={() => trocarTipo('empresa')}>
            Empresa
          </button>
        </div>

        <div className={empresa ? 'auth-grade compacta' : 'auth-grade'}>
          {/* paulo: campos so da empresa (aparecem quando escolhe "Empresa") */}
          {empresa && (
            <>
              <div className="auth-campo">
                <label htmlFor="cad-razao">Razão social</label>
                <input id="cad-razao" name="corporate_name" type="text" placeholder="Nome registrado da empresa"
                  autoComplete="organization" value={form.corporate_name} onChange={alterar} required />
              </div>

              <div className="auth-campo">
                <label htmlFor="cad-fantasia">Nome fantasia (opcional)</label>
                <input id="cad-fantasia" name="trade_name" type="text" placeholder="Como a empresa é conhecida"
                  value={form.trade_name} onChange={alterar} />
              </div>

              <div className="auth-campo">
                <label htmlFor="cad-cnpj">CNPJ</label>
                <input id="cad-cnpj" name="cnpj" type="text" inputMode="numeric"
                  placeholder="00.000.000/0000-00" maxLength={18}
                  value={form.cnpj} onChange={alterar} required />
              </div>
            </>
          )}

          <div className="auth-campo">
            {/* paulo: na empresa esse nome é o do responsavel legal (é ele quem faz login) */}
            <label htmlFor="cad-nome">{empresa ? 'Responsável legal' : 'Nome completo'}</label>
            <input id="cad-nome" name="name" type="text" placeholder={empresa ? 'Nome do responsável' : 'Seu nome'}
              autoComplete="name" value={form.name} onChange={alterar} required />
          </div>

          <div className="auth-campo">
            <label htmlFor="cad-email">E-mail</label>
            <input id="cad-email" name="email" type="email" placeholder="seu@email.com"
              autoComplete="email" value={form.email} onChange={alterar} required />
          </div>

          <div className="auth-campo">
            <label htmlFor="cad-cpf">{empresa ? 'CPF do responsável' : 'CPF'}</label>
            <input id="cad-cpf" name="cpf" type="text" inputMode="numeric"
              placeholder="000.000.000-00" maxLength={14}
              value={form.cpf} onChange={alterar} required />
          </div>

          <div className="auth-campo">
            <label htmlFor="cad-tel">Telefone</label>
            <input id="cad-tel" name="phone" type="tel" inputMode="numeric" placeholder="(48) 99999-9999" maxLength={15}
              autoComplete="tel" value={form.phone} onChange={alterar} required />
          </div>

          <div className="auth-campo">
            <label htmlFor="cad-senha">Senha</label>
            <div className="auth-campo-senha">
              <input id="cad-senha" name="password"
                type={mostrarSenha ? 'text' : 'password'}
                placeholder="Mínimo 4 caracteres" autoComplete="new-password"
                value={form.password} onChange={alterar} required />
              <button type="button" className="auth-olho"
                onClick={() => setMostrarSenha(!mostrarSenha)}
                aria-label={mostrarSenha ? 'Esconder senha' : 'Mostrar senha'}>
                {mostrarSenha ? <EyeOff size={16} /> : <Eye size={16} />}
              </button>
            </div>
          </div>

          <div className="auth-campo">
            <label htmlFor="cad-confirmar">Confirmar senha</label>
            <input id="cad-confirmar" name="confirmar"
              type={mostrarSenha ? 'text' : 'password'}
              placeholder="Repita a senha" autoComplete="new-password"
              value={form.confirmar} onChange={alterar} required />
          </div>
        </div>

        {erro && <p className="auth-erro" role="alert">{erro}</p>}

        <button type="submit" className="auth-botao" disabled={carregando}>
          {carregando ? 'Criando conta...' : 'Criar conta'}
        </button>
      </div>

      <p className="auth-troca">
        Já tem conta? <Link to="/login">Entrar</Link>
      </p>
    </form>
  );
}

export default Signup;
