require 'gosu'
class StarCatchGame < Gosu::Window
  WIDTH = 800
  HEIGHT = 600
  def initialize
    super WIDTH, HEIGHT
    self.caption = "Star Catch Game"    
    @player = Player.new
    @boss = Boss.new(400, 100)
    @stars = []
    @powerups = []
    @projectiles = []
    @game_state = :menu
    @selected_menu = 0
    @difficulty = :normal
    @paused = false
    @game_over = false
    @background_music = Gosu::Song.new("background_music.mp3")
    @background_music.play(true)
  end
  def update
    case @game_state
    when :menu
      update_menu
    when :playing
      update_gameplay
    when :paused
      update_pause
    when :game_over
      update_game_over
    end
  end

  def draw
    case @game_state
    when :menu
      draw_menu
    when :playing
      draw_gameplay
    when :paused
      draw_pause
    when :game_over
      draw_game_over
    end
  end
  def update_menu
    if Gosu.button_down?(Gosu::KbUp)
      @selected_menu = (@selected_menu - 1) % 4
    elsif Gosu.button_down?(Gosu::KbDown)
      @selected_menu = (@selected_menu + 1) % 4
    elsif Gosu.button_down?(Gosu::KbEnter)
      case @selected_menu
      when 0
        start_game
      when 1
        load_game
      when 2
        show_help
      when 3
        show_settings
      end
    end
  end
  def draw_menu
    draw_text("Main Menu", WIDTH / 2, HEIGHT / 4, Gosu::Color::WHITE)
    draw_text("New Game", WIDTH / 2, HEIGHT / 3, @selected_menu == 0 ? Gosu::Color::YELLOW : Gosu::Color::WHITE)
    draw_text("Load Game", WIDTH / 2, HEIGHT / 2.5, @selected_menu == 1 ? Gosu::Color::YELLOW : Gosu::Color::WHITE)
    draw_text("Help", WIDTH / 2, HEIGHT / 2, @selected_menu == 2 ? Gosu::Color::YELLOW : Gosu::Color::WHITE)
    draw_text("Settings", WIDTH / 2, HEIGHT / 1.8, @selected_menu == 3 ? Gosu::Color::YELLOW : Gosu::Color::WHITE)
  end
  def start_game
    @game_state = :playing
    @player = Player.new
    @boss = Boss.new(400, 100)
    @stars.clear
    @powerups.clear
    @projectiles.clear
    spawn_stars
    auto_save_game
  end
  def load_game
    puts "Load game functionality not implemented."
  end
  def show_help
    puts "Help functionality not implemented."
  end
  def show_settings
    puts "Settings functionality not implemented."
  end
  def update_gameplay
    return if @paused
    @player.update
    @boss.shoot_projectiles(@player)
    update_projectiles
    @boss.update
    update_boss_status
    spawn_stars
    spawn_powerups
    auto_save_game
  end
  def draw_gameplay
    @player.draw
    @boss.draw
    @stars.each(&:draw)
    @powerups.each(&:draw)
    @projectiles.each(&:draw)
    draw_text("HP Boss: #{@boss.hp}", 50, 50, Gosu::Color::WHITE)
    draw_text("Player Position: (#{@player.x}, #{@player.y})", 50, 80, Gosu::Color::WHITE)
  end
  def update_pause
    if Gosu.button_down?(Gosu::KbEnter)
      @paused = false
    elsif Gosu.button_down?(Gosu::KbEscape)
      close
    end
  end
  def draw_pause
    draw_text("Game Paused", WIDTH / 2, HEIGHT / 4, Gosu::Color::WHITE)
    draw_text("Press Enter to Resume", WIDTH / 2, HEIGHT / 3, Gosu::Color::YELLOW)
    draw_text("Press Escape to Exit", WIDTH / 2, HEIGHT / 2.5, Gosu::Color::YELLOW)
  end
  def update_game_over
    if Gosu.button_down?(Gosu::KbEnter)
      start_game
    end
  end
  def draw_game_over
    draw_text("Game Over", WIDTH / 2, HEIGHT / 4, Gosu::Color::WHITE)
    draw_text("Press Enter to Restart", WIDTH / 2, HEIGHT / 3, Gosu::Color::YELLOW)
  end
  def spawn_stars
    if rand < 0.02
      @stars << Star.new(rand(WIDTH), 0)
    end
  end
  def spawn_powerups
    if rand < 0.01
      @powerups << PowerUp.new(rand(WIDTH), 0)
    end
  end
  def auto_save_game
    File.open("save_game.dat", "w") do |file|
      file.puts @player.x
      file.puts @player.y
      file.puts @boss.hp
      file.puts @boss.alive
      file.puts @stars.length
      @stars.each do |star|
        file.puts "#{star.x},#{star.y}"
      end
      file.puts @powerups.length
      @powerups.each do |powerup|
        file.puts "#{powerup.x},#{powerup.y}"
      end
    end
    puts "Game auto-saved!"
  end
  def update_boss_status
    if @boss.hp <= 0
      @boss.alive = false
      puts "Boss defeated!"
      @game_state = :game_over
    end
  end
  def update_projectiles
    @projectiles.each(&:update)
    @projectiles.reject! { |projectile| !projectile.alive }
  end
  def draw_text(text, x, y, color)
    @font ||= Gosu::Font.new(20)
    @font.draw_text(text, x - @font.text_width(text) / 2, y, 0, 1, 1, color)
  end
end
class Player
  attr_reader :x, :y
  def initialize
    @x = StarCatchGame::WIDTH / 2
    @y = StarCatchGame::HEIGHT - 50
    @image = Gosu::Image.new("player.png")
  end
  def update
    if Gosu.button_down?(Gosu::KbLeft)
      @x -= 5
    elsif Gosu.button_down?(Gosu::KbRight)
      @x += 5
    end
    @x = [[@x, 0].max, StarCatchGame::WIDTH - @image.width].min
  end
  def draw
    @image.draw(@x, @y, 1)
  end
end
class Boss
  attr_reader :alive, :hp, :is_final_boss, :phase
  def initialize(x, y, is_final_boss = false)
    @x, @y = x, y
    @hp = 100
    @alive = true
    @is_final_boss = is_final_boss
    @phase = 1
    @projectiles = []
    @image = Gosu::Image.new("boss.png")
  end
  def update
    update_phase
    @x += 1 if @x < StarCatchGame::WIDTH - 50
    @x -= 1 if @x > 0
    update_projectiles
  end
  def update_phase
    if @hp <= 75 && @phase == 1
      @phase = 2
      puts "Boss entered Phase 2! Attacks are now more powerful!"
    elsif @hp <= 50 && @phase == 2
      @phase = 3
      puts "Boss entered Phase 3! Watch out for stronger attacks!"
    end
  end
  def shoot_projectiles(player)
    case @phase
    when 1
      projectile = Projectile.new(@x + 25, @y + 25, player)
      @projectiles << projectile
      puts "Boss (Phase 1) shooting simple projectiles at player."
    when 2
      projectile1 = Projectile.new(@x + 25, @y + 25, player, speed: 10)
      projectile2 = Projectile.new(@x + 25, @y + 25, player, speed: 12)
      @projectiles << projectile1
      @projectiles << projectile2
      puts "Boss (Phase 2) shooting stronger projectiles at player."
    when 3
      3.times do
        projectile = Projectile.new(@x + 25, @y + 25, player, speed: 15)
        @projectiles << projectile
      end
      puts "Boss (Phase 3) shooting multiple projectiles at player."
    end
  end
  def draw
    @image.draw(@x, @y, 1)
  end
  private
  def update_projectiles
    @projectiles.each(&:update)
    @projectiles.reject! { |projectile| !projectile.alive }
  end
end
class Star
  def initialize(x, y)
    @x, @y = x, y
    @image = Gosu::Image.new("star.png")
  end
  def draw
    @image.draw(@x, @y, 1)
  end
end
class PowerUp
  def initialize(x, y)
    @x, @y = x, y
    @image = Gosu::Image.new("powerup.png")
  end
  def draw
    @image.draw(@x, @y, 1)
  end
end
class Projectile
  attr_reader :alive
  def initialize(x, y, target, speed: 5)
    @x, @y = x, y
    @target = target
    @speed = speed
    @alive = true
    @image = Gosu::Image.new("projectile.png")
  end
  def update
    if @x < @target.x
      @x += @speed
    elsif @x > @target.x
      @x -= @speed
    end
    if @y < @target.y
      @y += @speed
    elsif @y > @target.y
      @y -= @speed
    end
    if Gosu.distance(@x, @y, @target.x, @target.y) < 20
      @alive = false
      puts "Projectile hit the player!"
    end
  end
  def draw
    @image.draw(@x, @y, 1)
  end
end
StarCatchGame.new.show