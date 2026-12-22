#include <string>

namespace scanner {

class Lexer {
public:
    Lexer(const std::string& input) : input_(input), pos_(0) {}

    Token next_token() {
        while (pos_ < input_.size()) {
            char c = input_[pos_];
            if (std::isspace(c)) {
                pos_++;
                continue;
            }
            return classify(c);
        }
        return Token::Eof;
    }

private:
    Token classify(char c) {
        if (std::isalpha(c)) return scan_identifier();
        if (std::isdigit(c)) return scan_number();
        return Token::Unknown;
    }

    std::string input_;
    size_t pos_;
};

} // namespace scanner
