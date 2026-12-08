{
  programs.pi-coding-agent = {
    enable = true;

    mutableSettings = true;
    settings = {
      defaultProvider = "deepseek";
      defaultModel = "deepseek-flash";
    };
  };
}
