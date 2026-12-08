# Ascend's client sends "multipart/form-data, boundary=…", which Rack 3.2.9+ rejects.
class MultipartContentTypeNormalizer
  COMMA_BEFORE_PARAMETERS = %r{\A(multipart/[^\s,;]+)\s*,}i

  def initialize(app)
    @app = app
  end

  def call(env)
    env["CONTENT_TYPE"] = env["CONTENT_TYPE"].sub(COMMA_BEFORE_PARAMETERS, '\1;') if env["CONTENT_TYPE"]&.match?(COMMA_BEFORE_PARAMETERS)
    @app.call(env)
  end
end
