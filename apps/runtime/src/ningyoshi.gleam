import gleam/io

pub fn main() -> Nil {
  io.println(startup_message())
}

/// The banner printed when the runtime process starts.
pub fn startup_message() -> String {
  "Ningyōshi runtime"
}
