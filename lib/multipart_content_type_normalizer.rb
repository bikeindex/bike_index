# Ascend's client sends "multipart/form-data, boundary=…", which Rack 3.2.9+ rejects.
class MultipartContentTypeNormalizer
  def initialize(app)
    @app = app
  end

  def call(env)
    env["CONTENT_TYPE"] = env["CONTENT_TYPE"].sub(%r{\A(multipart/[^,;]+)\s*,}i, '\1;') if env["CONTENT_TYPE"]
    @app.call(env)
  end
end
