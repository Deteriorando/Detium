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

Descrição: Este é um aplicativo que foca em leitura offline e com bons recursos de uso e que dê uma boa experiência ao usuário.

Links:
- Repositório: https://github.com/Deteriorando/Detium

Contatos:
- Discord: .deteriorando
- Twitter: @DeteSincero

Caso queira contribuir para o projeto considere fazer uma doação

Pix: arthurgamer9999yt@gmail.com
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
