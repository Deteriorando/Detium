/// Conteúdo editável da seção **Sobre o aplicativo** nas configurações gerais.
///
/// Edite os textos abaixo à vontade. O [aboutTemplate] aceita as variáveis:
/// - `{{app}}` → [appName]
/// - `{{version}}` → versão instalada (ex.: `0.9.0`)
/// - `{{creator}}` → [creator]
/// - `{{platform}}` → `Desktop` ou `Mobile`
class AppInformation {
  const AppInformation._();

  /// Nome exibido do aplicativo.
  static const String appName = 'Detium';

  /// Criador do aplicativo. Ajuste para o nome ou apelido desejado.
  static const String creator = 'Deteriorando';

  /// Texto usado quando a versão instalada não pode ser lida.
  static const String fallbackVersion = 'Não identificada';

  /// Modelo do texto exibido na seção **Sobre o aplicativo**.
  ///
  /// Substitua os trechos entre colchetes pelas informações desejadas.
  /// As variáveis entre chaves são preenchidas automaticamente.
  static const String aboutTemplate = '''
{{app}} é um leitor de PDF gratuito e de código aberto.

Versão: {{version}}
Criado por: {{creator}}
Plataforma: {{platform}}

Descrição:
[Escreva aqui a descrição do aplicativo.]

Recursos:
- [Liste aqui os recursos ou diferenciais que você quiser destacar.]

Links:
- Repositório: https://github.com/Deteriorando/Detium
- Site: [adicione um site, se houver]
- Contato: [adicione um contato, se houver]
''';

  /// Aplica as variáveis disponíveis ao [aboutTemplate].
  static String render({required String version, required String platform}) {
    return aboutTemplate
        .replaceAll('{{app}}', appName)
        .replaceAll('{{version}}', version)
        .replaceAll('{{creator}}', creator)
        .replaceAll('{{platform}}', platform);
  }
}
