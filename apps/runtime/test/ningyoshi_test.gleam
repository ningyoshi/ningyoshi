import ningyoshi
import unitest

pub fn main() -> Nil {
  unitest.main()
}

pub fn startup_message_test() {
  assert ningyoshi.startup_message() == "Ningyōshi runtime"
}
