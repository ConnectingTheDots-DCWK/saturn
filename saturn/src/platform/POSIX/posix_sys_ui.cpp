#include "posix_sys_ui.hpp"

namespace saturn
{
namespace platform
{
namespace posix
{

std::optional<bool> POSIXSystemUI::showQuestionDialog([[maybe_unused]] const std::string& _title,
                                                      [[maybe_unused]] const std::string& _message,
                                                      [[maybe_unused]] bool _allowCancel) const
{
    return std::nullopt;
}

void POSIXSystemUI::showInfoDialog([[maybe_unused]] const std::string& _title,
                                   [[maybe_unused]] const std::string& _message) const
{
}

void POSIXSystemUI::showWarningDialog([[maybe_unused]] const std::string& _title,
                                      [[maybe_unused]] const std::string& _message) const
{
}

void POSIXSystemUI::showErrorDialog([[maybe_unused]] const std::string& _title,
                                    [[maybe_unused]] const std::string& _message) const
{
}

void POSIXSystemUI::showSoftwareKeyboard([[maybe_unused]] const std::string& _text,
                                         [[maybe_unused]] uint32_t _selectionStart,
                                         [[maybe_unused]] uint32_t _selectionEnd) const
{
}

void POSIXSystemUI::hideSoftwareKeyboard() const {}

} // namespace posix
} // namespace platform
} // namespace saturn
